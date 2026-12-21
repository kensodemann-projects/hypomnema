import 'package:flutter_test/flutter_test.dart';
import 'package:hypomnema/features/goals/domain/calendar_period.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal_view.dart';

JournalingGoalEntry _entry({
  required String localDateTime,
  required DateTime createdAt,
  required int mood,
}) {
  return JournalingGoalEntry(
    localDateTime: localDateTime,
    createdAt: createdAt,
    mood: mood,
  );
}

JournalingGoalEntry _dated(String date, {int mood = 3}) {
  final year = int.parse(date.substring(0, 4));
  final month = int.parse(date.substring(5, 7));
  final day = int.parse(date.substring(8, 10));
  return JournalingGoalEntry(
    localDateTime: '${date}T12:00:00',
    createdAt: DateTime.utc(year, month, day, 12),
    mood: mood,
  );
}

void main() {
  final saturday = DateTime(2026, 11, 14, 12);

  test('Given the default goal with no entries, when the view is built, then the empty pill, setting, and streaks hold', () {
    // Given
    final goal = JournalingGoal.create(now: saturday);

    // When
    final view = journalingGoalView(
      goal: goal,
      now: saturday,
      entries: const [],
    );

    // Then
    expect(view.pillLabel, '0 of 1 today');
    expect(view.met, isFalse);
    expect(view.settingTitle, 'Once per day');
    expect(view.entryCount, 0);
    expect(view.targetCount, 1);
    expect(view.unit, 'today');
    expect(view.currentStreakLabel, '0 days');
    expect(view.longestStreakLabel, '0 days');
    expect(view.latestMood, isNull);
    expect(view.loggedToday, isFalse);
    expect(view.history, hasLength(1));
    expect(view.history.single.primary, 'Today, Nov 14');
    expect(view.history.single.secondary, 'In progress');
    expect(view.history.single.trailing, '0 of 1');
    expect(view.history.single.verdict, PeriodVerdict.inProgress);
  });

  test('Given one entry dated today with mood 4, when the view is built, then the pill is met and today shows that mood', () {
    // Given
    final goal = JournalingGoal.create(now: saturday);
    final entries = [
      _entry(
        localDateTime: '2026-11-14T08:02:00',
        createdAt: DateTime.utc(2026, 11, 14, 14, 2),
        mood: 4,
      ),
    ];

    // When
    final view = journalingGoalView(
      goal: goal,
      now: saturday,
      entries: entries,
    );

    // Then
    expect(view.pillLabel, '1 of 1 today');
    expect(view.met, isTrue);
    expect(view.entryCount, 1);
    expect(view.targetCount, 1);
    expect(view.unit, 'today');
    expect(view.loggedToday, isTrue);
    expect(view.latestMood, 4);
    expect(view.history.single.primary, 'Today, Nov 14');
    expect(view.history.single.secondary, 'Met · in progress');
    expect(view.history.single.trailing, '1 of 1');
    expect(view.history.single.verdict, PeriodVerdict.met);
  });

  test('Given a weekly goal of 4 with three entries this week and none today, when the view is built, then the weekly contract holds', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 4,
      period: 'week',
      startDate: '2026-11-01',
    );
    final entries = [
      _entry(
        localDateTime: '2026-11-13T21:40:00',
        createdAt: DateTime.utc(2026, 11, 14, 3, 40),
        mood: 3,
      ),
      _entry(
        localDateTime: '2026-11-12T10:00:00',
        createdAt: DateTime.utc(2026, 11, 12, 16),
        mood: 5,
      ),
      _entry(
        localDateTime: '2026-11-10T09:00:00',
        createdAt: DateTime.utc(2026, 11, 10, 15),
        mood: 2,
      ),
    ];

    // When
    final view = journalingGoalView(
      goal: goal,
      now: saturday,
      entries: entries,
    );

    // Then
    expect(view.settingTitle, '4 times per week');
    expect(view.pillLabel, '3 of 4 this week');
    expect(view.entryCount, 3);
    expect(view.targetCount, 4);
    expect(view.unit, 'this week');
    expect(view.met, isFalse);
    expect(view.loggedToday, isFalse);
    expect(view.latestMood, 3);
    expect(view.currentStreakLabel, '0 weeks');
    expect(view.longestStreakLabel, '0 weeks');
    expect(view.history.map((row) => row.primary).toList(), [
      'Week of Nov 8',
      'Week of Nov 1',
    ]);
    expect(view.history[0].secondary, 'In progress');
    expect(view.history[0].trailing, '3 of 4');
    expect(view.history[0].verdict, PeriodVerdict.inProgress);
    expect(view.history[1].secondary, 'Missed');
    expect(view.history[1].trailing, '0 of 4');
    expect(view.history[1].verdict, PeriodVerdict.missed);
  });

  test('Given a monthly goal of 20 with no entries, when the view is built, then the setting, unit, and month row match', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 20,
      period: 'month',
      startDate: '2026-11-01',
    );

    // When
    final view = journalingGoalView(
      goal: goal,
      now: saturday,
      entries: const [],
    );

    // Then
    expect(view.settingTitle, '20 times per month');
    expect(view.pillLabel, '0 of 20 this month');
    expect(view.unit, 'this month');
    expect(view.entryCount, 0);
    expect(view.targetCount, 20);
    expect(view.met, isFalse);
    expect(view.currentStreakLabel, '0 months');
    expect(view.longestStreakLabel, '0 months');
    expect(view.history.single.primary, 'November');
    expect(view.history.single.secondary, 'In progress');
    expect(view.history.single.trailing, '0 of 20');
    expect(view.history.single.verdict, PeriodVerdict.inProgress);
  });

  test('Given count 1 and count 2 for each period, when the setting title is built, then it uses Once or N times', () {
    // Given
    JournalingGoal goal({required int count, required String period}) {
      return JournalingGoal.restore(
        count: count,
        period: period,
        startDate: '2026-11-14',
      );
    }

    // When
    String title({required int count, required String period}) {
      return journalingGoalView(
        goal: goal(count: count, period: period),
        now: saturday,
        entries: const [],
      ).settingTitle;
    }

    // Then
    expect(title(count: 1, period: 'day'), 'Once per day');
    expect(title(count: 2, period: 'day'), '2 times per day');
    expect(title(count: 1, period: 'week'), 'Once per week');
    expect(title(count: 4, period: 'week'), '4 times per week');
    expect(title(count: 1, period: 'month'), 'Once per month');
    expect(title(count: 20, period: 'month'), '20 times per month');
  });

  test('Given five entries against a once-per-day goal, when the view is built, then the pill is over target and met', () {
    // Given
    final goal = JournalingGoal.create(now: saturday);
    final entries = [
      for (var hour = 8; hour <= 12; hour++)
        _entry(
          localDateTime: '2026-11-14T${hour.toString().padLeft(2, '0')}:00:00',
          createdAt: DateTime.utc(2026, 11, 14, hour + 6),
          mood: hour - 7,
        ),
    ];

    // When
    final view = journalingGoalView(
      goal: goal,
      now: saturday,
      entries: entries,
    );

    // Then
    expect(view.pillLabel, '5 of 1 today');
    expect(view.entryCount, 5);
    expect(view.targetCount, 1);
    expect(view.met, isTrue);
    expect(view.loggedToday, isTrue);
    expect(view.history.single.secondary, 'Met · in progress');
    expect(view.history.single.trailing, '5 of 1');
    expect(view.history.single.verdict, PeriodVerdict.met);
  });

  test('Given an entry before startDate on an active goal, when the view is built, then it is excluded from the count but still supplies mood', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 1,
      period: 'day',
      startDate: '2026-11-10',
    );
    final entries = [
      _entry(
        localDateTime: '2026-11-09T08:00:00',
        createdAt: DateTime.utc(2026, 11, 9, 14),
        mood: 2,
      ),
    ];

    // When
    final view = journalingGoalView(
      goal: goal,
      now: saturday,
      entries: entries,
    );

    // Then
    expect(view.pillLabel, '0 of 1 today');
    expect(view.entryCount, 0);
    expect(view.met, isFalse);
    expect(view.loggedToday, isFalse);
    expect(view.latestMood, 2);
    expect(view.history.map((row) => row.primary).toList(), [
      'Today, Nov 14',
      'Fri, Nov 13',
      'Thu, Nov 12',
      'Wed, Nov 11',
      'Tue, Nov 10',
    ]);
    expect(
      view.history
          .skip(1)
          .every(
            (row) =>
                row.secondary == 'Missed' &&
                row.verdict == PeriodVerdict.missed,
          ),
      isTrue,
    );
  });

  test('Given an entry dated today before startDate, when the view is built, then Today and mood still show and history is empty', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 1,
      period: 'day',
      startDate: '2026-11-15',
    );
    final entries = [
      _entry(
        localDateTime: '2026-11-14T08:00:00',
        createdAt: DateTime.utc(2026, 11, 14, 14),
        mood: 2,
      ),
    ];

    // When
    final view = journalingGoalView(
      goal: goal,
      now: saturday,
      entries: entries,
    );
    final slice = journalingHistorySlice(view.history, pages: 1);

    // Then
    expect(view.pillLabel, '0 of 1 today');
    expect(view.settingTitle, 'Once per day');
    expect(view.entryCount, 0);
    expect(view.met, isFalse);
    expect(view.loggedToday, isTrue);
    expect(view.latestMood, 2);
    expect(view.currentStreakLabel, '0 days');
    expect(view.history, isEmpty);
    expect(slice.rows, isEmpty);
    expect(slice.hasOlder, isFalse);
  });

  test('Given equal createdAt values, when the latest mood is chosen, then the later localDateTime wins', () {
    // Given
    final goal = JournalingGoal.create(now: saturday);
    final createdAt = DateTime.utc(2026, 11, 14, 18);
    final entries = [
      _entry(
        localDateTime: '2026-11-14T08:00:00',
        createdAt: createdAt,
        mood: 1,
      ),
      _entry(
        localDateTime: '2026-11-14T10:00:00',
        createdAt: createdAt,
        mood: 5,
      ),
    ];

    // When
    final view = journalingGoalView(
      goal: goal,
      now: saturday,
      entries: entries,
    );

    // Then
    expect(view.latestMood, 5);
    expect(view.entryCount, 2);
    expect(view.pillLabel, '2 of 1 today');
  });

  test('Given a later createdAt on an earlier calendar date, when the latest mood is chosen, then that entry wins', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 1,
      period: 'day',
      startDate: '2026-11-10',
    );
    final entries = [
      _entry(
        localDateTime: '2026-11-14T08:00:00',
        createdAt: DateTime.utc(2026, 11, 14, 14),
        mood: 2,
      ),
      _entry(
        localDateTime: '2026-11-10T08:00:00',
        createdAt: DateTime.utc(2026, 11, 15, 14),
        mood: 5,
      ),
    ];

    // When
    final view = journalingGoalView(
      goal: goal,
      now: saturday,
      entries: entries,
    );

    // Then
    expect(view.latestMood, 5);
    expect(view.loggedToday, isTrue);
    expect(view.entryCount, 1);
  });

  test('Given daily entries from Nov 4 through Nov 14 except Nov 7, when the view is built, then history is newest first with mock verdict labels', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 1,
      period: 'day',
      startDate: '2026-11-04',
    );
    final entries = [
      for (var day = 4; day <= 14; day++)
        if (day != 7) _dated('2026-11-${day.toString().padLeft(2, '0')}'),
    ];

    // When
    final view = journalingGoalView(
      goal: goal,
      now: saturday,
      entries: entries,
    );
    final slice = journalingHistorySlice(view.history, pages: 1);

    // Then
    expect(view.pillLabel, '1 of 1 today');
    expect(view.met, isTrue);
    expect(view.currentStreakLabel, '7 days');
    expect(view.longestStreakLabel, '7 days');
    expect(view.history.map((row) => row.primary).toList(), [
      'Today, Nov 14',
      'Fri, Nov 13',
      'Thu, Nov 12',
      'Wed, Nov 11',
      'Tue, Nov 10',
      'Mon, Nov 9',
      'Sun, Nov 8',
      'Sat, Nov 7',
      'Fri, Nov 6',
      'Thu, Nov 5',
      'Wed, Nov 4',
    ]);
    expect(view.history.map((row) => row.secondary).toList(), [
      'Met · in progress',
      'Met',
      'Met',
      'Met',
      'Met',
      'Met',
      'Met',
      'Missed',
      'Met',
      'Met',
      'Met',
    ]);
    expect(view.history.map((row) => row.trailing).toList(), [
      '1 of 1',
      '1 of 1',
      '1 of 1',
      '1 of 1',
      '1 of 1',
      '1 of 1',
      '1 of 1',
      '0 of 1',
      '1 of 1',
      '1 of 1',
      '1 of 1',
    ]);
    expect(view.history[7].verdict, PeriodVerdict.missed);
    expect(view.history.first.verdict, PeriodVerdict.met);
    expect(slice.rows, hasLength(11));
    expect(slice.hasOlder, isFalse);
  });

  test('Given a week goal started mid-week with no entries, when the next week begins, then the first row is in progress and the older row is partial', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 1,
      period: 'week',
      startDate: '2026-12-04',
    );

    // When
    final view = journalingGoalView(
      goal: goal,
      now: DateTime(2026, 12, 6, 12),
      entries: const [],
    );

    // Then
    expect(view.currentStreakLabel, '0 weeks');
    expect(view.longestStreakLabel, '0 weeks');
    expect(view.history, hasLength(2));
    expect(view.history[0].primary, 'Week of Dec 6');
    expect(view.history[0].secondary, 'In progress');
    expect(view.history[0].trailing, '0 of 1');
    expect(view.history[0].verdict, PeriodVerdict.inProgress);
    expect(view.history[1].primary, 'Week of Nov 29');
    expect(view.history[1].secondary, 'Partial · started Fri, Dec 4');
    expect(view.history[1].trailing, '0 of 1');
    expect(view.history[1].verdict, PeriodVerdict.partial);
  });

  test('Given a monthly goal changed to weekly mid-week, when that first week ends unmet, then the partial row names the change day', () {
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
    final view = journalingGoalView(
      goal: goal,
      now: DateTime(2026, 11, 15, 12),
      entries: [_dated('2026-11-11'), _dated('2026-11-12')],
    );

    // Then
    final partial = view.history.firstWhere(
      (row) => row.verdict == PeriodVerdict.partial,
    );
    expect(partial.primary, 'Week of Nov 8');
    expect(partial.secondary, 'Partial · started Wed, Nov 11');
    expect(partial.trailing, '2 of 3');
  });

  test('Given a monthly goal changed to weekly mid-week, when the count later changes in that week, then the partial row still names the weekly start', () {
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
    final view = journalingGoalView(
      goal: goal,
      now: DateTime(2026, 11, 15, 12),
      entries: [_dated('2026-11-11'), _dated('2026-11-12')],
    );

    // Then
    final partial = view.history.firstWhere(
      (row) => row.verdict == PeriodVerdict.partial,
    );
    expect(partial.primary, 'Week of Nov 8');
    expect(partial.secondary, 'Partial · started Wed, Nov 11');
    expect(partial.trailing, '2 of 4');
  });

  test('Given a weekly goal started mid-week, when only the count changes later in that week, then the partial row names the start day', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 4,
      period: 'week',
      startDate: '2026-11-11',
      changes: [
        {'count': 3, 'period': 'week', 'effectiveDate': '2026-11-11'},
        {'count': 4, 'period': 'week', 'effectiveDate': '2026-11-13'},
      ],
    );

    // When
    final view = journalingGoalView(
      goal: goal,
      now: DateTime(2026, 11, 15, 12),
      entries: [_dated('2026-11-11'), _dated('2026-11-12')],
    );

    // Then
    final partial = view.history.firstWhere(
      (row) => row.verdict == PeriodVerdict.partial,
    );
    expect(partial.primary, 'Week of Nov 8');
    expect(partial.secondary, 'Partial · started Wed, Nov 11');
    expect(partial.trailing, '2 of 4');
  });

  test('Given a met first week and a met current week, when the view is built, then the current row is Met · in progress and the streak is 2 weeks', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 1,
      period: 'week',
      startDate: '2026-12-04',
    );
    final entries = [_dated('2026-12-04'), _dated('2026-12-06')];

    // When
    final view = journalingGoalView(
      goal: goal,
      now: DateTime(2026, 12, 6, 12),
      entries: entries,
    );

    // Then
    expect(view.pillLabel, '1 of 1 this week');
    expect(view.met, isTrue);
    expect(view.currentStreakLabel, '2 weeks');
    expect(view.longestStreakLabel, '2 weeks');
    expect(view.history[0].primary, 'Week of Dec 6');
    expect(view.history[0].secondary, 'Met · in progress');
    expect(view.history[0].verdict, PeriodVerdict.met);
    expect(view.history[1].primary, 'Week of Nov 29');
    expect(view.history[1].secondary, 'Met');
    expect(view.history[1].verdict, PeriodVerdict.met);
  });

  test('Given three met days, a missed day, and a later met day, when the view is built, then the streak labels are 1 day and 3 days', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 1,
      period: 'day',
      startDate: '2026-12-07',
    );
    final entries = [
      _dated('2026-12-07'),
      _dated('2026-12-08'),
      _dated('2026-12-09'),
      _dated('2026-12-11'),
    ];

    // When
    final view = journalingGoalView(
      goal: goal,
      now: DateTime(2026, 12, 11, 10),
      entries: entries,
    );

    // Then
    expect(view.currentStreakLabel, '1 day');
    expect(view.longestStreakLabel, '3 days');
    expect(view.history.first.primary, 'Today, Dec 11');
    expect(view.history.first.secondary, 'Met · in progress');
  });

  test('Given one met week before an in-progress week, when the view is built, then both streak labels are 1 week', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 1,
      period: 'week',
      startDate: '2026-11-01',
    );

    // When
    final view = journalingGoalView(
      goal: goal,
      now: saturday,
      entries: [_dated('2026-11-01')],
    );

    // Then
    expect(view.currentStreakLabel, '1 week');
    expect(view.longestStreakLabel, '1 week');
  });

  test('Given one met month before an in-progress month, when the view is built, then both streak labels are 1 month', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 1,
      period: 'month',
      startDate: '2026-11-01',
    );

    // When
    final view = journalingGoalView(
      goal: goal,
      now: DateTime(2026, 12, 14, 12),
      entries: [_dated('2026-11-02')],
    );

    // Then
    expect(view.settingTitle, 'Once per month');
    expect(view.currentStreakLabel, '1 month');
    expect(view.longestStreakLabel, '1 month');
    expect(view.history.map((row) => row.primary).toList(), [
      'December',
      'November',
    ]);
    expect(view.history[0].secondary, 'In progress');
    expect(view.history[1].secondary, 'Met');
  });

  test('Given two met months before an in-progress month, when the view is built, then both streak labels are 2 months', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 1,
      period: 'month',
      startDate: '2026-01-01',
    );

    // When
    final view = journalingGoalView(
      goal: goal,
      now: DateTime(2026, 3, 2, 12),
      entries: [_dated('2026-01-05'), _dated('2026-02-05')],
    );

    // Then
    expect(view.currentStreakLabel, '2 months');
    expect(view.longestStreakLabel, '2 months');
    expect(view.history.map((row) => row.primary).toList(), [
      'March',
      'February',
      'January',
    ]);
  });

  test('Given 29 daily periods, when history is paged, then the first page is 14, each press adds 14, and the control hides when none remain', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 1,
      period: 'day',
      startDate: '2026-11-16',
    );
    final view = journalingGoalView(
      goal: goal,
      now: DateTime(2026, 12, 14, 12),
      entries: const [],
    );

    // When
    final first = journalingHistorySlice(view.history, pages: 1);
    final second = journalingHistorySlice(view.history, pages: 2);
    final third = journalingHistorySlice(view.history, pages: 3);

    // Then
    expect(view.history, hasLength(29));
    expect(first.rows, hasLength(14));
    expect(first.hasOlder, isTrue);
    expect(first.rows.first.primary, 'Today, Dec 14');
    expect(first.rows.last.primary, 'Tue, Dec 1');
    expect(second.rows, hasLength(28));
    expect(second.hasOlder, isTrue);
    expect(second.rows[14].primary, 'Mon, Nov 30');
    expect(second.rows.last.primary, 'Tue, Nov 17');
    expect(third.rows, hasLength(29));
    expect(third.hasOlder, isFalse);
    expect(third.rows.last.primary, 'Mon, Nov 16');
    expect(third.rows.last.secondary, 'Missed');
  });

  test('Given exactly 14 periods, when the first page is taken, then every row is shown and no older periods remain', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 1,
      period: 'day',
      startDate: '2026-12-01',
    );
    final view = journalingGoalView(
      goal: goal,
      now: DateTime(2026, 12, 14, 12),
      entries: const [],
    );

    // When
    final slice = journalingHistorySlice(view.history, pages: 1);

    // Then
    expect(view.history, hasLength(14));
    expect(slice.rows, hasLength(14));
    expect(slice.hasOlder, isFalse);
  });

  test('Given 15 periods, when the second page is taken, then the last row appears and no older periods remain', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 1,
      period: 'day',
      startDate: '2026-11-30',
    );
    final view = journalingGoalView(
      goal: goal,
      now: DateTime(2026, 12, 14, 12),
      entries: const [],
    );

    // When
    final first = journalingHistorySlice(view.history, pages: 1);
    final second = journalingHistorySlice(view.history, pages: 2);

    // Then
    expect(view.history, hasLength(15));
    expect(first.rows, hasLength(14));
    expect(first.hasOlder, isTrue);
    expect(second.rows, hasLength(15));
    expect(second.hasOlder, isFalse);
    expect(second.rows.last.primary, 'Mon, Nov 30');
  });

  test('Given a day that ended last year, when the view is built, then that row includes the year and today does not', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 1,
      period: 'day',
      startDate: '2026-12-31',
    );

    // When
    final view = journalingGoalView(
      goal: goal,
      now: DateTime(2027, 1, 1, 12),
      entries: const [],
    );

    // Then
    expect(view.history.map((row) => row.primary).toList(), [
      'Today, Jan 1',
      'Thu, Dec 31, 2026',
    ]);
    expect(view.history[0].secondary, 'In progress');
    expect(view.history[1].secondary, 'Missed');
  });

  test('Given a week that starts in the previous year, when the view is built, then the row names that Sunday and year', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 1,
      period: 'week',
      startDate: '2026-12-27',
    );

    // When
    final view = journalingGoalView(
      goal: goal,
      now: DateTime(2027, 1, 2, 12),
      entries: const [],
    );

    // Then
    expect(view.history.single.primary, 'Week of Dec 27, 2026');
    expect(view.history.single.secondary, 'In progress');
    expect(view.pillLabel, '0 of 1 this week');
  });

  test('Given a partial month in the previous year, when the view is built, then the month and the start date include that year', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 2,
      period: 'month',
      startDate: '2026-12-09',
    );

    // When
    final view = journalingGoalView(
      goal: goal,
      now: DateTime(2027, 1, 15, 12),
      entries: const [],
    );

    // Then
    expect(view.history, hasLength(2));
    expect(view.history[0].primary, 'January');
    expect(view.history[0].secondary, 'In progress');
    expect(view.history[0].trailing, '0 of 2');
    expect(view.history[1].primary, 'December 2026');
    expect(view.history[1].secondary, 'Partial · started Wed, Dec 9, 2026');
    expect(view.history[1].trailing, '0 of 2');
    expect(view.history[1].verdict, PeriodVerdict.partial);
  });

  test('Given daily journaling through Nov 15, when the view is built after a monthly change, then November is current and earlier days keep daily titles', () {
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
    final entries = [
      for (var day = 1; day <= 15; day++)
        _dated('2026-11-${day.toString().padLeft(2, '0')}'),
    ];

    // When
    final view = journalingGoalView(
      goal: goal,
      now: DateTime(2026, 11, 15, 12),
      entries: entries,
    );

    // Then
    expect(view.pillLabel, '15 of 20 this month');
    expect(view.settingTitle, '20 times per month');
    expect(view.currentStreakLabel, '0 months');
    expect(view.longestStreakLabel, '0 months');
    expect(view.history.first.primary, 'November');
    expect(view.history.first.secondary, 'In progress');
    expect(view.history.first.trailing, '15 of 20');
    expect(view.history[1].kind, JournalingHistoryRowKind.marker);
    expect(
      view.history[1].primary,
      'Goal changed to 20 times per month on Nov 15',
    );
    expect(view.history[2].primary, 'Sat, Nov 14 (1/day)');
    expect(view.history[2].trailing, '1 of 1');
  });

  test('Given a monthly-to-daily change on Nov 15, when the view is built, then phone and desktop interrupted copy match the contract', () {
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
    final entries = [
      for (var day = 1; day <= 12; day++)
        _dated('2026-11-${day.toString().padLeft(2, '0')}'),
    ];
    final now = DateTime(2026, 11, 15, 12);

    // When
    final phone = journalingGoalView(goal: goal, now: now, entries: entries);
    final desktop = journalingGoalView(
      goal: goal,
      now: now,
      entries: entries,
      desktop: true,
    );

    // Then
    expect(phone.pillLabel, '0 of 1 today');
    expect(phone.currentStreakLabel, '0 days');
    expect(phone.history.first.primary, 'Today, Nov 15');
    expect(phone.history[1].kind, JournalingHistoryRowKind.marker);
    expect(phone.history[1].primary, 'Goal changed to once per day on Nov 15');
    expect(phone.history[2].primary, 'Nov 1 – 14 (20 per month)');
    expect(phone.history[2].secondary, 'Interrupted by change');
    expect(phone.history[2].trailing, '12 entries');
    expect(phone.history[2].verdict, PeriodVerdict.interrupted);
    expect(desktop.history[2].primary, 'Nov 1 – Nov 14 (20 per month)');
    expect(
      desktop.history[2].secondary,
      'Interrupted by change · neither met nor missed',
    );
    expect(desktop.history[2].trailing, '12 entries');
  });

  test('Given a previous-year interrupted range in one month, when the view is built, then the phone end date stays a day number', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 1,
      period: 'day',
      startDate: '2025-11-01',
      changes: [
        {'count': 20, 'period': 'month', 'effectiveDate': '2025-11-01'},
        {'count': 1, 'period': 'day', 'effectiveDate': '2025-11-15'},
      ],
    );
    final now = DateTime(2026, 1, 2, 12);

    // When
    final phone = journalingGoalView(goal: goal, now: now, entries: const []);
    final desktop = journalingGoalView(
      goal: goal,
      now: now,
      entries: const [],
      desktop: true,
    );

    // Then
    expect(
      phone.history.any(
        (row) => row.primary == 'Nov 1, 2025 – 14 (20 per month)',
      ),
      isTrue,
    );
    expect(
      desktop.history.any(
        (row) => row.primary == 'Nov 1, 2025 – Nov 14, 2025 (20 per month)',
      ),
      isTrue,
    );
  });

  test('Given a weekly-to-daily change, when the phone view is built, then earlier weeks use the short setting suffix', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 1,
      period: 'day',
      startDate: '2026-10-11',
      changes: [
        {'count': 3, 'period': 'week', 'effectiveDate': '2026-10-11'},
        {'count': 1, 'period': 'day', 'effectiveDate': '2026-11-04'},
      ],
    );

    // When
    final view = journalingGoalView(
      goal: goal,
      now: DateTime(2026, 11, 14, 12),
      entries: [
        _dated('2026-10-11'),
        _dated('2026-10-12'),
        _dated('2026-10-13'),
        _dated('2026-11-01'),
        _dated('2026-11-02'),
      ],
    );

    // Then
    expect(
      view.history.any((row) => row.primary == 'Week of Oct 25 (3/wk)'),
      isTrue,
    );
    expect(
      view.history.any((row) => row.primary == 'Nov 1 – 3 (3 per week)'),
      isTrue,
    );
  });

  test('Given history remains, when pages is below 1, then the slice is empty and older periods still remain', () {
    // Given
    final goal = JournalingGoal.create(now: saturday);
    final view = journalingGoalView(
      goal: goal,
      now: saturday,
      entries: const [],
    );

    // When
    final slice = journalingHistorySlice(view.history, pages: 0);

    // Then
    expect(slice.rows, isEmpty);
    expect(slice.hasOlder, isTrue);
  });
}
