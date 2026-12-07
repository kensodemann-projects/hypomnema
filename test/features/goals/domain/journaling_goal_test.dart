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
}
