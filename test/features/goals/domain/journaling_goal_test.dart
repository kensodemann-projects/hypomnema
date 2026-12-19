import 'package:flutter_test/flutter_test.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal.dart';

void main() {
  test('Given local instants on 7 December 2026, when a goal is created, then count is 1, period is day, and the start date is that calendar day', () {
    // Given
    final early = DateTime(2026, 12, 7, 0, 30);
    final late = DateTime(2026, 12, 7, 23, 30);

    // When
    final atStartOfDay = JournalingGoal.create(now: early);
    final atEndOfDay = JournalingGoal.create(now: late);

    // Then
    expect(JournalingGoal.id, 'journaling');
    expect(atStartOfDay.count, 1);
    expect(atStartOfDay.period, JournalingPeriod.day);
    expect(atStartOfDay.startDate, '2026-12-07');
    expect(atEndOfDay.count, 1);
    expect(atEndOfDay.period, JournalingPeriod.day);
    expect(atEndOfDay.startDate, '2026-12-07');
  });

  test('Given count 3 and period week, when a goal is restored, then those stored values are kept', () {
    // Given, when
    final goal = JournalingGoal.restore(
      count: 3,
      period: 'week',
      startDate: '2026-01-02',
    );

    // Then
    expect(JournalingGoal.id, 'journaling');
    expect(goal.count, 3);
    expect(goal.period, JournalingPeriod.week);
    expect(goal.startDate, '2026-01-02');
    expect(goal.changes, isEmpty);
  });

  test('Given a count of at least 1 and a period of day or month, when a goal is restored, then the stored values are kept', () {
    // Given, when
    final day = JournalingGoal.restore(
      count: 1,
      period: 'day',
      startDate: '2026-12-07',
    );
    final month = JournalingGoal.restore(
      count: 2,
      period: 'month',
      startDate: '2024-02-29',
    );

    // Then
    expect(day.count, 1);
    expect(day.period, JournalingPeriod.day);
    expect(day.startDate, '2026-12-07');
    expect(month.count, 2);
    expect(month.period, JournalingPeriod.month);
    expect(month.startDate, '2024-02-29');
  });

  test('Given a count below 1, when a goal is restored, then InvalidJournalingGoalException is thrown', () {
    // Given, when, then
    expect(
      () => JournalingGoal.restore(
        count: 0,
        period: 'day',
        startDate: '2026-12-07',
      ),
      throwsA(isA<InvalidJournalingGoalException>()),
    );
    expect(
      () => JournalingGoal.restore(
        count: -1,
        period: 'week',
        startDate: '2026-12-07',
      ),
      throwsA(isA<InvalidJournalingGoalException>()),
    );
  });

  test('Given an unknown period, when a goal is restored, then InvalidJournalingGoalException is thrown', () {
    // Given, when, then
    expect(
      () => JournalingGoal.restore(
        count: 1,
        period: 'year',
        startDate: '2026-12-07',
      ),
      throwsA(isA<InvalidJournalingGoalException>()),
    );
    expect(
      () =>
          JournalingGoal.restore(count: 1, period: '', startDate: '2026-12-07'),
      throwsA(isA<InvalidJournalingGoalException>()),
    );
  });

  test('Given a start date that is not a real YYYY-MM-DD day, when a goal is restored, then InvalidJournalingGoalException is thrown', () {
    // Given, when, then
    for (final startDate in [
      '2026-02-31',
      '2026-02-29',
      '2026-13-01',
      '2026-12-7',
      '',
    ]) {
      expect(
        () => JournalingGoal.restore(
          count: 1,
          period: 'day',
          startDate: startDate,
        ),
        throwsA(isA<InvalidJournalingGoalException>()),
      );
    }
  });

  test('Given an invalid journaling goal exception, when it is converted to a string, then the string names that failure', () {
    expect(
      const InvalidJournalingGoalException().toString(),
      'Invalid journaling goal.',
    );
  });

  test('Given stored changes, when a goal is restored, then the current setting and each change are kept', () {
    // Given, when
    final goal = JournalingGoal.restore(
      count: 20,
      period: 'month',
      startDate: '2026-11-01',
      changes: [
        {'count': 1, 'period': 'day', 'effectiveDate': '2026-11-01'},
        {'count': 20, 'period': 'month', 'effectiveDate': '2026-11-15'},
      ],
    );

    // Then
    expect(goal.count, 20);
    expect(goal.period, JournalingPeriod.month);
    expect(goal.startDate, '2026-11-01');
    expect(goal.changes, hasLength(2));
    expect(goal.changes[0].count, 1);
    expect(goal.changes[0].period, JournalingPeriod.day);
    expect(goal.changes[0].effectiveDate, '2026-11-01');
    expect(goal.changes[1].count, 20);
    expect(goal.changes[1].period, JournalingPeriod.month);
    expect(goal.changes[1].effectiveDate, '2026-11-15');
  });

  test('Given a missing or empty changes field, when a goal is restored, then the current setting has applied since the start date', () {
    // Given, when
    final missing = JournalingGoal.restore(
      count: 1,
      period: 'day',
      startDate: '2026-12-07',
    );
    final empty = JournalingGoal.restore(
      count: 1,
      period: 'day',
      startDate: '2026-12-07',
      changes: const [],
    );

    // Then
    expect(missing.changes, isEmpty);
    expect(empty.changes, isEmpty);
  });

  test('Given an invalid change, when a goal is restored, then InvalidJournalingGoalException is thrown', () {
    // Given, when, then
    expect(
      () => JournalingGoal.restore(
        count: 20,
        period: 'month',
        startDate: '2026-11-01',
        changes: [
          {'count': 0, 'period': 'day', 'effectiveDate': '2026-11-01'},
          {'count': 20, 'period': 'month', 'effectiveDate': '2026-11-15'},
        ],
      ),
      throwsA(isA<InvalidJournalingGoalException>()),
    );
    expect(
      () => JournalingGoal.restore(
        count: 20,
        period: 'month',
        startDate: '2026-11-01',
        changes: [
          {'count': 1, 'period': 'year', 'effectiveDate': '2026-11-01'},
          {'count': 20, 'period': 'month', 'effectiveDate': '2026-11-15'},
        ],
      ),
      throwsA(isA<InvalidJournalingGoalException>()),
    );
    expect(
      () => JournalingGoal.restore(
        count: 20,
        period: 'month',
        startDate: '2026-11-01',
        changes: [
          {'count': 1, 'period': 'day', 'effectiveDate': '2026-11-01'},
          {'count': 20, 'period': 'month', 'effectiveDate': '2026-02-31'},
        ],
      ),
      throwsA(isA<InvalidJournalingGoalException>()),
    );
  });

  test('Given a once-per-day goal, when a new count and period are saved, then the original setting and the new setting are recorded', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 1,
      period: 'day',
      startDate: '2026-11-01',
    );

    // When
    final saved = goal.applyChange(
      count: 20,
      period: JournalingPeriod.month,
      now: DateTime(2026, 11, 15, 9),
    );

    // Then
    expect(saved.count, 20);
    expect(saved.period, JournalingPeriod.month);
    expect(saved.startDate, '2026-11-01');
    expect(saved.changes, hasLength(2));
    expect(saved.changes[0].count, 1);
    expect(saved.changes[0].period, JournalingPeriod.day);
    expect(saved.changes[0].effectiveDate, '2026-11-01');
    expect(saved.changes[1].count, 20);
    expect(saved.changes[1].period, JournalingPeriod.month);
    expect(saved.changes[1].effectiveDate, '2026-11-15');
  });

  test('Given a goal that already changed, when a later day is saved, then the new setting is appended', () {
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
    final saved = goal.applyChange(
      count: 1,
      period: JournalingPeriod.day,
      now: DateTime(2026, 11, 20, 18),
    );

    // Then
    expect(saved.count, 1);
    expect(saved.period, JournalingPeriod.day);
    expect(saved.startDate, '2026-11-01');
    expect(saved.changes, hasLength(3));
    expect(saved.changes.last.effectiveDate, '2026-11-20');
    expect(saved.changes.last.count, 1);
    expect(saved.changes.last.period, JournalingPeriod.day);
  });

  test('Given a change already saved today, when another setting is saved the same day, then that day keeps one change', () {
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
    final saved = goal.applyChange(
      count: 3,
      period: JournalingPeriod.week,
      now: DateTime(2026, 11, 15, 21),
    );

    // Then
    expect(saved.count, 3);
    expect(saved.period, JournalingPeriod.week);
    expect(saved.changes, hasLength(2));
    expect(saved.changes.last.count, 3);
    expect(saved.changes.last.period, JournalingPeriod.week);
    expect(saved.changes.last.effectiveDate, '2026-11-15');
  });

  test('Given a change already saved today, when the previous setting is saved the same day, then today\'s change is dropped', () {
    // Given
    final first =
        JournalingGoal.restore(
          count: 1,
          period: 'day',
          startDate: '2026-11-01',
        ).applyChange(
          count: 20,
          period: JournalingPeriod.month,
          now: DateTime(2026, 11, 15, 9),
        );
    final later = first.applyChange(
      count: 1,
      period: JournalingPeriod.day,
      now: DateTime(2026, 11, 20, 9),
    );

    // When
    final restoredToday = later.applyChange(
      count: 20,
      period: JournalingPeriod.month,
      now: DateTime(2026, 11, 20, 18),
    );
    final restoredOriginal = first.applyChange(
      count: 1,
      period: JournalingPeriod.day,
      now: DateTime(2026, 11, 15, 21),
    );

    // Then
    expect(restoredToday.count, 20);
    expect(restoredToday.period, JournalingPeriod.month);
    expect(restoredToday.changes, hasLength(2));
    expect(restoredToday.changes.last.effectiveDate, '2026-11-15');
    expect(restoredOriginal.count, 1);
    expect(restoredOriginal.period, JournalingPeriod.day);
    expect(restoredOriginal.startDate, '2026-11-01');
    expect(restoredOriginal.changes, isEmpty);
  });

  test('Given a count below 1, when a change is saved, then InvalidJournalingGoalException is thrown', () {
    // Given
    final goal = JournalingGoal.create(now: DateTime(2026, 11, 1));

    // When, then
    expect(
      () => goal.applyChange(
        count: 0,
        period: JournalingPeriod.week,
        now: DateTime(2026, 11, 15),
      ),
      throwsA(isA<InvalidJournalingGoalException>()),
    );
  });
}
