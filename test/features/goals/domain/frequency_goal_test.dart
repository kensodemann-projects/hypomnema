import 'package:flutter_test/flutter_test.dart';
import 'package:hypomnema/features/goals/domain/frequency_goal.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal.dart';

void main() {
  test('Given name Exercise, count 4, period week, and start date 2026-12-07, when a goal is created, then those values, type frequency, and UTC createdAt are stored', () {
    // Given
    const id = 'goal-1';
    final now = DateTime(2026, 12, 7, 15, 30);

    // When
    final goal = FrequencyGoal.create(
      id: id,
      name: 'Exercise',
      count: 4,
      period: JournalingPeriod.week,
      startDate: '2026-12-07',
      now: now,
    );

    // Then
    expect(goal.id, id);
    expect(goal.name, 'Exercise');
    expect(goal.description, isNull);
    expect(goal.count, 4);
    expect(goal.period, JournalingPeriod.week);
    expect(goal.startDate, '2026-12-07');
    expect(FrequencyGoal.type, 'frequency');
    expect(goal.createdAt, now.toUtc());
    expect(goal.createdAt.isUtc, isTrue);
  });

  test('Given an optional description with surrounding whitespace, when a goal is created, then the trimmed description is stored', () {
    final goal = FrequencyGoal.create(
      id: 'goal-1',
      name: 'Exercise',
      description: '  Daily runs  ',
      count: 1,
      period: JournalingPeriod.day,
      startDate: '2026-12-07',
      now: DateTime(2026, 12, 7),
    );

    expect(goal.description, 'Daily runs');
  });

  test('Given a blank description, when a goal is created, then description is absent', () {
    final goal = FrequencyGoal.create(
      id: 'goal-1',
      name: 'Exercise',
      description: '   ',
      count: 1,
      period: JournalingPeriod.day,
      startDate: '2026-12-07',
      now: DateTime(2026, 12, 7),
    );

    expect(goal.description, isNull);
  });

  test('Given a past or future start date, when a goal is created, then the start date is accepted', () {
    final past = FrequencyGoal.create(
      id: 'past',
      name: 'Past',
      count: 1,
      period: JournalingPeriod.day,
      startDate: '2020-01-01',
      now: DateTime(2026, 12, 7),
    );
    final future = FrequencyGoal.create(
      id: 'future',
      name: 'Future',
      count: 1,
      period: JournalingPeriod.day,
      startDate: '2030-01-01',
      now: DateTime(2026, 12, 7),
    );

    expect(past.startDate, '2020-01-01');
    expect(future.startDate, '2030-01-01');
  });

  test('Given stored frequency fields, when a goal is restored, then those values are kept', () {
    final createdAt = DateTime.utc(2026, 12, 7, 12);

    final goal = FrequencyGoal.restore(
      id: 'goal-2',
      name: 'Read',
      description: 'Books',
      type: 'frequency',
      count: 3,
      period: 'month',
      startDate: '2026-01-15',
      createdAt: createdAt,
    );

    expect(goal.id, 'goal-2');
    expect(goal.name, 'Read');
    expect(goal.description, 'Books');
    expect(goal.count, 3);
    expect(goal.period, JournalingPeriod.month);
    expect(goal.startDate, '2026-01-15');
    expect(goal.createdAt, createdAt);
  });

  test('Given start date 2026-12-08, when status is evaluated on 7 December 2026, then status is upcoming', () {
    final goal = FrequencyGoal.create(
      id: 'goal-1',
      name: 'Exercise',
      count: 1,
      period: JournalingPeriod.day,
      startDate: '2026-12-08',
      now: DateTime(2026, 12, 7),
    );

    expect(
      goal.statusAt(DateTime(2026, 12, 7, 23, 59)),
      FrequencyGoalStatus.upcoming,
    );
  });

  test('Given start date 2026-12-08, when status is evaluated on 8 December 2026, then status is active', () {
    final goal = FrequencyGoal.create(
      id: 'goal-1',
      name: 'Exercise',
      count: 1,
      period: JournalingPeriod.day,
      startDate: '2026-12-08',
      now: DateTime(2026, 12, 7),
    );

    expect(
      goal.statusAt(DateTime(2026, 12, 8, 0, 0)),
      FrequencyGoalStatus.active,
    );
  });

  test('Given an empty name, when a goal is created, then InvalidFrequencyGoalException is thrown', () {
    expect(
      () => FrequencyGoal.create(
        id: 'goal-1',
        name: '   ',
        count: 1,
        period: JournalingPeriod.day,
        startDate: '2026-12-07',
        now: DateTime(2026, 12, 7),
      ),
      throwsA(isA<InvalidFrequencyGoalException>()),
    );
  });

  test('Given count 0, when a goal is created, then InvalidFrequencyGoalException is thrown', () {
    expect(
      () => FrequencyGoal.create(
        id: 'goal-1',
        name: 'Exercise',
        count: 0,
        period: JournalingPeriod.week,
        startDate: '2026-12-07',
        now: DateTime(2026, 12, 7),
      ),
      throwsA(isA<InvalidFrequencyGoalException>()),
    );
  });

  test('Given a start date that is not a real YYYY-MM-DD day, when a goal is created, then InvalidFrequencyGoalException is thrown', () {
    for (final startDate in ['2026-02-31', '2026-13-01', '2026-12-7', '']) {
      expect(
        () => FrequencyGoal.create(
          id: 'goal-1',
          name: 'Exercise',
          count: 1,
          period: JournalingPeriod.day,
          startDate: startDate,
          now: DateTime(2026, 12, 7),
        ),
        throwsA(isA<InvalidFrequencyGoalException>()),
      );
    }
  });

  test('Given an empty id or id journaling, when a goal is created, then InvalidFrequencyGoalException is thrown', () {
    expect(
      () => FrequencyGoal.create(
        id: '',
        name: 'Exercise',
        count: 1,
        period: JournalingPeriod.day,
        startDate: '2026-12-07',
        now: DateTime(2026, 12, 7),
      ),
      throwsA(isA<InvalidFrequencyGoalException>()),
    );
    expect(
      () => FrequencyGoal.create(
        id: JournalingGoal.id,
        name: 'Exercise',
        count: 1,
        period: JournalingPeriod.day,
        startDate: '2026-12-07',
        now: DateTime(2026, 12, 7),
      ),
      throwsA(isA<InvalidFrequencyGoalException>()),
    );
  });

  test('Given an unknown period, when a goal is restored, then InvalidFrequencyGoalException is thrown', () {
    expect(
      () => FrequencyGoal.restore(
        id: 'goal-1',
        name: 'Exercise',
        type: 'frequency',
        count: 1,
        period: 'year',
        startDate: '2026-12-07',
        createdAt: DateTime.utc(2026, 12, 7),
      ),
      throwsA(isA<InvalidFrequencyGoalException>()),
    );
  });

  test('Given a type other than frequency, when a goal is restored, then InvalidFrequencyGoalException is thrown', () {
    expect(
      () => FrequencyGoal.restore(
        id: 'goal-1',
        name: 'Exercise',
        type: 'journaling',
        count: 1,
        period: 'day',
        startDate: '2026-12-07',
        createdAt: DateTime.utc(2026, 12, 7),
      ),
      throwsA(isA<InvalidFrequencyGoalException>()),
    );
  });

  test('Given a description with a newline, when a goal is created, then InvalidFrequencyGoalException is thrown', () {
    expect(
      () => FrequencyGoal.create(
        id: 'goal-1',
        name: 'Exercise',
        description: 'line one\nline two',
        count: 1,
        period: JournalingPeriod.day,
        startDate: '2026-12-07',
        now: DateTime(2026, 12, 7),
      ),
      throwsA(isA<InvalidFrequencyGoalException>()),
    );
  });

  test('Given an invalid frequency goal exception, when it is converted to a string, then the string names that failure', () {
    expect(
      const InvalidFrequencyGoalException().toString(),
      'Invalid frequency goal.',
    );
  });
}
