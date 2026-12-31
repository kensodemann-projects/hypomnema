import 'package:flutter_test/flutter_test.dart';
import 'package:hypomnema/features/goals/domain/calendar_period.dart';
import 'package:hypomnema/features/goals/domain/frequency_goal.dart';
import 'package:hypomnema/features/goals/domain/frequency_goal_progress.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal.dart';
import 'package:hypomnema/features/goals/domain/tracking_entry.dart';

FrequencyGoal _weeklyGoal({required int count, required String startDate}) {
  return FrequencyGoal.create(
    id: 'goal-1',
    name: 'Exercise',
    count: count,
    period: JournalingPeriod.week,
    startDate: startDate,
    now: DateTime(2026, 11, 1),
  );
}

TrackingEntry _dated(String date, {required String id}) {
  final year = int.parse(date.substring(0, 4));
  final month = int.parse(date.substring(5, 7));
  final day = int.parse(date.substring(8, 10));
  return TrackingEntry.create(
    id: id,
    localDateTime: DateTime(year, month, day, 12),
    now: DateTime.utc(year, month, day),
  );
}

void main() {
  test('Given weekly count 4 with four entries this week, when progress is calculated, then the current week is met', () {
    final goal = _weeklyGoal(count: 4, startDate: '2026-11-01');
    final now = DateTime(2026, 12, 5, 12);
    final entries = [
      _dated('2026-12-01', id: 'e1'),
      _dated('2026-12-02', id: 'e2'),
      _dated('2026-12-03', id: 'e3'),
      _dated('2026-12-04', id: 'e4'),
    ];

    final progress = frequencyGoalProgress(
      goal: goal,
      now: now,
      entries: entries,
    );

    final current = progress.periods.last;

    expect(progress.status, FrequencyGoalStatus.active);
    expect(current.current, isTrue);
    expect(current.verdict, PeriodVerdict.met);
    expect(current.entryCount, 4);
    expect(progress.currentPeriodEntryCount, 4);
  });

  test('Given weekly count 4 with five entries this week, when progress is calculated, then the entry count is 5 and still met', () {
    final goal = _weeklyGoal(count: 4, startDate: '2026-11-01');
    final now = DateTime(2026, 12, 5, 12);
    final entries = [
      _dated('2026-12-01', id: 'e1'),
      _dated('2026-12-02', id: 'e2'),
      _dated('2026-12-03', id: 'e3'),
      _dated('2026-12-04', id: 'e4'),
      _dated('2026-12-05', id: 'e5'),
    ];

    final progress = frequencyGoalProgress(
      goal: goal,
      now: now,
      entries: entries,
    );

    final current = progress.periods.last;

    expect(current.entryCount, 5);
    expect(current.verdict, PeriodVerdict.met);
    expect(progress.currentPeriodEntryCount, 5);
  });

  test('Given an entry dated today, when progress is calculated, then loggedToday is true', () {
    final goal = _weeklyGoal(count: 4, startDate: '2026-11-01');
    final now = DateTime(2026, 12, 5, 12);
    final entries = [_dated('2026-12-05', id: 'e1')];

    final progress = frequencyGoalProgress(
      goal: goal,
      now: now,
      entries: entries,
    );

    expect(progress.loggedToday, isTrue);
  });

  test('Given only earlier entries, when progress is calculated, then loggedToday is false', () {
    final goal = _weeklyGoal(count: 4, startDate: '2026-11-01');
    final now = DateTime(2026, 12, 5, 12);
    final entries = [_dated('2026-12-04', id: 'e1')];

    final progress = frequencyGoalProgress(
      goal: goal,
      now: now,
      entries: entries,
    );

    expect(progress.loggedToday, isFalse);
  });

  test('Given an upcoming goal, when progress is calculated, then status is upcoming and there are no periods', () {
    final goal = FrequencyGoal.create(
      id: 'goal-1',
      name: 'Exercise',
      count: 4,
      period: JournalingPeriod.week,
      startDate: '2026-12-10',
      now: DateTime(2026, 12, 1),
    );
    final now = DateTime(2026, 12, 9, 12);

    final progress = frequencyGoalProgress(
      goal: goal,
      now: now,
      entries: const [],
    );

    expect(progress.status, FrequencyGoalStatus.upcoming);
    expect(progress.periods, isEmpty);
    expect(progress.currentStreak, 0);
    expect(progress.longestStreak, 0);
    expect(progress.currentPeriodEntryCount, 0);
  });

  test('Given a goal that starts mid-week and misses the count, when the next week begins, then the first week is partial', () {
    final goal = _weeklyGoal(count: 4, startDate: '2026-12-04');
    final now = DateTime(2026, 12, 6, 12);

    final progress = frequencyGoalProgress(
      goal: goal,
      now: now,
      entries: const [],
    );

    expect(progress.periods, hasLength(2));
    expect(progress.periods[0].verdict, PeriodVerdict.partial);
    expect(progress.periods[0].entryCount, 0);
    expect(progress.periods[1].verdict, PeriodVerdict.inProgress);
    expect(progress.currentPeriodEntryCount, 0);
  });

  test('Given met periods before a missed day and a later met day, when progress is calculated, then streaks match the judgment', () {
    final goal = FrequencyGoal.create(
      id: 'goal-1',
      name: 'Exercise',
      count: 1,
      period: JournalingPeriod.day,
      startDate: '2026-12-07',
      now: DateTime(2026, 12, 7),
    );
    final now = DateTime(2026, 12, 11, 10);
    final entries = [
      _dated('2026-12-07', id: 'e1'),
      _dated('2026-12-08', id: 'e2'),
      _dated('2026-12-09', id: 'e3'),
      _dated('2026-12-11', id: 'e4'),
    ];

    final progress = frequencyGoalProgress(
      goal: goal,
      now: now,
      entries: entries,
    );

    expect(progress.currentStreak, 1);
    expect(progress.longestStreak, 3);
  });
}
