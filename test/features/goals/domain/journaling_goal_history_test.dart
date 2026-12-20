import 'package:flutter_test/flutter_test.dart';
import 'package:hypomnema/features/goals/domain/calendar_period.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal_history.dart';

List<String> _days(String start, String end) {
  final dates = <String>[];
  var cursor = DateTime(
    int.parse(start.substring(0, 4)),
    int.parse(start.substring(5, 7)),
    int.parse(start.substring(8, 10)),
  );
  final last = DateTime(
    int.parse(end.substring(0, 4)),
    int.parse(end.substring(5, 7)),
    int.parse(end.substring(8, 10)),
  );
  while (!cursor.isAfter(last)) {
    String two(int value) => value.toString().padLeft(2, '0');
    dates.add(
      '${cursor.year.toString().padLeft(4, '0')}-${two(cursor.month)}-${two(cursor.day)}',
    );
    cursor = DateTime(cursor.year, cursor.month, cursor.day + 1);
  }
  return dates;
}

List<JournalingHistoryItem> _periods(JournalingGoalHistory history) {
  return [
    for (final item in history.items)
      if (!item.isMarker) item,
  ];
}

List<JournalingHistoryItem> _markers(JournalingGoalHistory history) {
  return [
    for (final item in history.items)
      if (item.isMarker) item,
  ];
}

void main() {
  test('Given a goal with no changes, when history is judged, then it matches the single-setting engine', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 1,
      period: 'day',
      startDate: '2026-12-07',
    );
    const entryDates = ['2026-12-07', '2026-12-08'];
    final now = DateTime(2026, 12, 9, 10);

    // When
    final history = judgeJournalingGoalHistory(
      goal: goal,
      now: now,
      entryDates: entryDates,
    );
    final judgment = judgeCalendarPeriods(
      count: 1,
      period: JournalingPeriod.day,
      startDate: '2026-12-07',
      now: now,
      entryDates: entryDates,
    );

    // Then
    expect(history.items, hasLength(judgment.periods.length));
    expect(_markers(history), isEmpty);
    for (var i = 0; i < judgment.periods.length; i++) {
      expect(history.items[i].startDate, judgment.periods[i].startDate);
      expect(history.items[i].endDate, judgment.periods[i].endDate);
      expect(history.items[i].entryCount, judgment.periods[i].entryCount);
      expect(history.items[i].verdict, judgment.periods[i].verdict);
      expect(history.items[i].current, judgment.periods[i].current);
    }
    expect(history.currentStreak, judgment.currentStreak);
    expect(history.longestStreak, judgment.longestStreak);
    expect(history.currentEntryCount, 0);
  });

  test('Given daily journaling through Nov 15, when the goal changes to 20 per month that day, then November counts those entries and earlier daily results stay', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 20,
      period: 'month',
      startDate: '2026-11-01',
      changes: [
        {'count': 1, 'period': 'day', 'effectiveDate': '2026-11-01'},
        {'count': 20, 'period': 'month', 'effectiveDate': '2026-11-15'},
      ],
    );
    final entryDates = _days('2026-11-01', '2026-11-15');

    // When
    final history = judgeJournalingGoalHistory(
      goal: goal,
      now: DateTime(2026, 11, 15, 12),
      entryDates: entryDates,
    );

    // Then
    final periods = _periods(history);
    expect(periods.last.startDate, '2026-11-01');
    expect(periods.last.endDate, '2026-11-30');
    expect(periods.last.entryCount, 15);
    expect(periods.last.verdict, PeriodVerdict.inProgress);
    expect(periods.last.current, isTrue);
    expect(periods.last.count, 20);
    expect(periods.last.period, JournalingPeriod.month);
    expect(history.currentEntryCount, 15);
    expect(_markers(history), hasLength(1));
    expect(_markers(history).single.count, 20);
    expect(_markers(history).single.period, JournalingPeriod.month);
    expect(_markers(history).single.effectiveDate, '2026-11-15');
    expect(
      periods.where((item) => item.period == JournalingPeriod.day).map((item) {
        return item.startDate;
      }),
      _days('2026-11-01', '2026-11-14'),
    );
    expect(
      periods.any(
        (item) =>
            item.startDate == '2026-11-15' &&
            item.period == JournalingPeriod.day,
      ),
      isFalse,
    );
    expect(
      periods.firstWhere((item) => item.startDate == '2026-11-14').entryCount,
      1,
    );
  });

  test('Given 12 monthly entries through Nov 14, when the goal changes to once per day on Nov 15, then Nov 1–14 is interrupted and later days are daily', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 1,
      period: 'day',
      startDate: '2026-11-01',
      changes: [
        {'count': 20, 'period': 'month', 'effectiveDate': '2026-11-01'},
        {'count': 1, 'period': 'day', 'effectiveDate': '2026-11-15'},
      ],
    );
    final entryDates = _days('2026-11-01', '2026-11-12');

    // When
    final history = judgeJournalingGoalHistory(
      goal: goal,
      now: DateTime(2026, 11, 16, 12),
      entryDates: [...entryDates, '2026-11-15'],
    );

    // Then
    final periods = _periods(history);
    expect(history.currentEntryCount, 0);
    expect(periods.last.startDate, '2026-11-16');
    expect(periods.last.period, JournalingPeriod.day);
    expect(periods.last.current, isTrue);
    expect(
      periods.firstWhere((item) => item.startDate == '2026-11-15').entryCount,
      1,
    );
    expect(_markers(history).single.effectiveDate, '2026-11-15');
    expect(_markers(history).single.period, JournalingPeriod.day);
    final interrupted = periods.firstWhere(
      (item) => item.verdict == PeriodVerdict.interrupted,
    );
    expect(interrupted.startDate, '2026-11-01');
    expect(interrupted.endDate, '2026-11-14');
    expect(interrupted.entryCount, 12);
    expect(interrupted.count, 20);
    expect(interrupted.period, JournalingPeriod.month);
    expect(
      periods.any(
        (item) =>
            item.startDate == '2026-11-15' &&
            item.entryCount == 1 &&
            item.verdict != PeriodVerdict.interrupted,
      ),
      isTrue,
    );
  });

  test('Given a weekly goal, when it changes to monthly on Tuesday Dec 1 2026, then Nov 29–30 is interrupted and December starts Dec 1', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 8,
      period: 'month',
      startDate: '2026-11-01',
      changes: [
        {'count': 3, 'period': 'week', 'effectiveDate': '2026-11-01'},
        {'count': 8, 'period': 'month', 'effectiveDate': '2026-12-01'},
      ],
    );

    // When
    final history = judgeJournalingGoalHistory(
      goal: goal,
      now: DateTime(2026, 12, 1, 12),
      entryDates: ['2026-11-29', '2026-11-30', '2026-12-01'],
    );

    // Then
    final interrupted = _periods(history)
        .firstWhere((item) => item.verdict == PeriodVerdict.interrupted);
    expect(interrupted.startDate, '2026-11-29');
    expect(interrupted.endDate, '2026-11-30');
    expect(interrupted.entryCount, 2);
    expect(interrupted.period, JournalingPeriod.week);
    expect(interrupted.count, 3);
    final december = _periods(history).last;
    expect(december.startDate, '2026-12-01');
    expect(december.endDate, '2026-12-31');
    expect(december.entryCount, 1);
    expect(december.period, JournalingPeriod.month);
    expect(december.current, isTrue);
    expect(
      _periods(history).any(
        (item) =>
            item.period == JournalingPeriod.week &&
            item.startDate == '2026-11-22',
      ),
      isTrue,
    );
  });

  test('Given a daily goal, when only the count changes, then completed days keep the old count and today uses the new count', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 2,
      period: 'day',
      startDate: '2026-12-01',
      changes: [
        {'count': 1, 'period': 'day', 'effectiveDate': '2026-12-01'},
        {'count': 2, 'period': 'day', 'effectiveDate': '2026-12-10'},
      ],
    );
    final entryDates = _days('2026-12-01', '2026-12-10');

    // When
    final history = judgeJournalingGoalHistory(
      goal: goal,
      now: DateTime(2026, 12, 10, 12),
      entryDates: entryDates,
    );

    // Then
    final periods = _periods(history);
    expect(periods.last.startDate, '2026-12-10');
    expect(periods.last.count, 2);
    expect(periods.last.entryCount, 1);
    expect(periods.last.verdict, PeriodVerdict.inProgress);
    expect(history.currentEntryCount, 1);
    final dec9 = periods.firstWhere((item) => item.startDate == '2026-12-09');
    expect(dec9.count, 1);
    expect(dec9.verdict, PeriodVerdict.met);
    expect(
      periods.any((item) => item.verdict == PeriodVerdict.interrupted),
      isFalse,
    );
  });

  test('Given a monthly goal, when it changes to weekly mid-week, then only entries on or after the change day count toward the new week', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 3,
      period: 'week',
      startDate: '2026-11-01',
      changes: [
        {'count': 20, 'period': 'month', 'effectiveDate': '2026-11-01'},
        {'count': 3, 'period': 'week', 'effectiveDate': '2026-11-11'},
      ],
    );

    // When
    final history = judgeJournalingGoalHistory(
      goal: goal,
      now: DateTime(2026, 11, 12, 12),
      entryDates: [
        '2026-11-08',
        '2026-11-09',
        '2026-11-10',
        '2026-11-11',
        '2026-11-12',
      ],
    );

    // Then
    expect(history.currentEntryCount, 2);
    final current = _periods(history).last;
    expect(current.startDate, '2026-11-08');
    expect(current.endDate, '2026-11-14');
    expect(current.entryCount, 2);
    expect(current.period, JournalingPeriod.week);
    expect(current.current, isTrue);
    final interrupted = _periods(history)
        .firstWhere((item) => item.verdict == PeriodVerdict.interrupted);
    expect(interrupted.startDate, '2026-11-01');
    expect(interrupted.endDate, '2026-11-10');
    expect(interrupted.entryCount, 3);
  });

  test('Given a monthly goal changed to weekly mid-week, when that first week ends unmet, then the week is partial', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 3,
      period: 'week',
      startDate: '2026-11-01',
      changes: [
        {'count': 20, 'period': 'month', 'effectiveDate': '2026-11-01'},
        {'count': 3, 'period': 'week', 'effectiveDate': '2026-11-11'},
      ],
    );

    // When
    final history = judgeJournalingGoalHistory(
      goal: goal,
      now: DateTime(2026, 11, 15, 12),
      entryDates: ['2026-11-11', '2026-11-12'],
    );

    // Then
    final firstWeek = _periods(history).firstWhere(
      (item) =>
          item.period == JournalingPeriod.week &&
          item.startDate == '2026-11-08',
    );
    expect(firstWeek.endDate, '2026-11-14');
    expect(firstWeek.entryCount, 2);
    expect(firstWeek.verdict, PeriodVerdict.partial);
    expect(firstWeek.current, isFalse);
    expect(history.currentStreak, 0);
    expect(history.longestStreak, 0);
  });

  test('Given a weekly goal, when only the count changes mid-week, then the containing week is judged in full', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 3,
      period: 'week',
      startDate: '2026-11-01',
      changes: [
        {'count': 2, 'period': 'week', 'effectiveDate': '2026-11-01'},
        {'count': 3, 'period': 'week', 'effectiveDate': '2026-11-11'},
      ],
    );

    // When
    final history = judgeJournalingGoalHistory(
      goal: goal,
      now: DateTime(2026, 11, 15, 12),
      entryDates: ['2026-11-08', '2026-11-11', '2026-11-12'],
    );

    // Then
    final firstWeek = _periods(history)
        .firstWhere((item) => item.startDate == '2026-11-08');
    expect(firstWeek.entryCount, 3);
    expect(firstWeek.count, 3);
    expect(firstWeek.verdict, PeriodVerdict.met);
  });

  test('Given a monthly goal changed to weekly mid-week, when the count later changes in that week, then the first week stays partial', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 4,
      period: 'week',
      startDate: '2026-11-01',
      changes: [
        {'count': 20, 'period': 'month', 'effectiveDate': '2026-11-01'},
        {'count': 3, 'period': 'week', 'effectiveDate': '2026-11-11'},
        {'count': 4, 'period': 'week', 'effectiveDate': '2026-11-13'},
      ],
    );

    // When
    final history = judgeJournalingGoalHistory(
      goal: goal,
      now: DateTime(2026, 11, 15, 12),
      entryDates: ['2026-11-11', '2026-11-12'],
    );

    // Then
    final firstWeek = _periods(history).firstWhere(
      (item) =>
          item.period == JournalingPeriod.week &&
          item.startDate == '2026-11-08',
    );
    expect(firstWeek.endDate, '2026-11-14');
    expect(firstWeek.entryCount, 2);
    expect(firstWeek.count, 4);
    expect(firstWeek.verdict, PeriodVerdict.partial);
    expect(firstWeek.settingStartDate, '2026-11-11');
    expect(firstWeek.current, isFalse);
    expect(history.currentStreak, 0);
    expect(history.longestStreak, 0);
  });

  test('Given met daily periods, when the goal changes to monthly, then streaks use only the current monthly setting', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 20,
      period: 'month',
      startDate: '2026-11-01',
      changes: [
        {'count': 1, 'period': 'day', 'effectiveDate': '2026-11-01'},
        {'count': 20, 'period': 'month', 'effectiveDate': '2026-11-15'},
      ],
    );

    // When
    final history = judgeJournalingGoalHistory(
      goal: goal,
      now: DateTime(2026, 11, 15, 12),
      entryDates: _days('2026-11-01', '2026-11-15'),
    );

    // Then
    expect(history.currentStreak, 0);
    expect(history.longestStreak, 0);
  });

  test('Given a missed month and an interrupted remainder, when later daily periods are met, then the current streak ignores those earlier results', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 1,
      period: 'day',
      startDate: '2026-10-01',
      changes: [
        {'count': 20, 'period': 'month', 'effectiveDate': '2026-10-01'},
        {'count': 1, 'period': 'day', 'effectiveDate': '2026-11-15'},
      ],
    );

    // When
    final history = judgeJournalingGoalHistory(
      goal: goal,
      now: DateTime(2026, 11, 16, 12),
      entryDates: [
        '2026-10-02',
        ..._days('2026-11-01', '2026-11-12'),
        '2026-11-15',
        '2026-11-16',
      ],
    );

    // Then
    expect(
      _periods(history).any(
        (item) =>
            item.startDate == '2026-10-01' &&
            item.verdict == PeriodVerdict.missed,
      ),
      isTrue,
    );
    expect(
      _periods(history)
          .any((item) => item.verdict == PeriodVerdict.interrupted),
      isTrue,
    );
    expect(history.currentStreak, 2);
    expect(history.longestStreak, 2);
  });

  test('Given a same-day replacement, when history is judged, then the last saved setting owns today', () {
    // Given
    final goal =
        JournalingGoal.restore(count: 1, period: 'day', startDate: '2026-11-01')
            .applyChange(
              count: 20,
              period: JournalingPeriod.month,
              now: DateTime(2026, 11, 15, 9),
            )
            .applyChange(
              count: 3,
              period: JournalingPeriod.week,
              now: DateTime(2026, 11, 15, 18),
            );

    // When
    final history = judgeJournalingGoalHistory(
      goal: goal,
      now: DateTime(2026, 11, 15, 18),
      entryDates: _days('2026-11-01', '2026-11-15'),
    );

    // Then
    expect(_markers(history), hasLength(1));
    expect(_markers(history).single.count, 3);
    expect(_markers(history).single.period, JournalingPeriod.week);
    expect(_periods(history).last.period, JournalingPeriod.week);
    expect(_periods(history).last.count, 3);
    expect(_periods(history).last.current, isTrue);
  });
}
