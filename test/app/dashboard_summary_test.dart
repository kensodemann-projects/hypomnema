import 'package:flutter_test/flutter_test.dart';
import 'package:hypomnema/app/dashboard_summary.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal.dart';

DashboardEntry _entry({
  required String localDateTime,
  required DateTime createdAt,
  required int mood,
}) {
  return DashboardEntry(
    localDateTime: localDateTime,
    createdAt: createdAt,
    mood: mood,
  );
}

void main() {
  final saturday = DateTime(2026, 11, 14, 12);

  test('Given Saturday, November 14, 2026, when the header is built, then phone and desktop match the contract', () {
    // When
    final header = dashboardHeader(now: saturday);

    // Then
    expect(header.phone, 'Sat, Nov 14 · Week of Nov 8–14');
    expect(header.desktop, 'Saturday, November 14 · Week of Nov 8–14');
  });

  test('Given Sunday, November 29, 2026, when the header is built, then the week spans November and December', () {
    // When
    final header = dashboardHeader(now: DateTime(2026, 11, 29, 9));

    // Then
    expect(header.phone, 'Sun, Nov 29 · Week of Nov 29–Dec 5');
    expect(header.desktop, 'Sunday, November 29 · Week of Nov 29–Dec 5');
  });

  test('Given Sunday, December 27, 2026, when the header is built, then the week spans the year boundary', () {
    // When
    final header = dashboardHeader(now: DateTime(2026, 12, 27, 9));

    // Then
    expect(header.phone, 'Sun, Dec 27 · Week of Dec 27, 2026–Jan 2, 2027');
    expect(
      header.desktop,
      'Sunday, December 27 · Week of Dec 27, 2026–Jan 2, 2027',
    );
  });

  test('Given the default goal with no entries, when the panel is summarized, then the empty contract holds', () {
    // Given
    final goal = JournalingGoal.create(now: saturday);

    // When
    final summary = journalingPanelSummary(
      goal: goal,
      now: saturday,
      entries: const [],
    );

    // Then
    expect(summary.setting, 'Journal once per day');
    expect(summary.entryCount, 0);
    expect(summary.targetCount, 1);
    expect(summary.unit, 'today');
    expect(summary.met, isFalse);
    expect(summary.loggedToday, isFalse);
    expect(summary.latestMood, isNull);
  });

  test('Given one entry dated today with mood 4, when the panel is summarized, then Today and that mood are set', () {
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
    final summary = journalingPanelSummary(
      goal: goal,
      now: saturday,
      entries: entries,
    );

    // Then
    expect(summary.setting, 'Journal once per day');
    expect(summary.entryCount, 1);
    expect(summary.targetCount, 1);
    expect(summary.unit, 'today');
    expect(summary.met, isTrue);
    expect(summary.loggedToday, isTrue);
    expect(summary.latestMood, 4);
  });

  test('Given a weekly goal of 4 with three entries this week and none today, when summarized, then the weekly contract holds', () {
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
    final summary = journalingPanelSummary(
      goal: goal,
      now: saturday,
      entries: entries,
    );

    // Then
    expect(summary.setting, 'Journal 4 times per week');
    expect(summary.entryCount, 3);
    expect(summary.targetCount, 4);
    expect(summary.unit, 'this week');
    expect(summary.met, isFalse);
    expect(summary.loggedToday, isFalse);
    expect(summary.latestMood, 3);
  });

  test('Given a monthly goal of 20, when summarized, then the setting and unit match the contract', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 20,
      period: 'month',
      startDate: '2026-11-01',
    );

    // When
    final summary = journalingPanelSummary(
      goal: goal,
      now: saturday,
      entries: const [],
    );

    // Then
    expect(summary.setting, 'Journal 20 times per month');
    expect(summary.unit, 'this month');
    expect(summary.entryCount, 0);
    expect(summary.targetCount, 20);
    expect(summary.met, isFalse);
  });

  test('Given five entries against a once-per-day goal, when summarized, then the count is over target and met', () {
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
    final summary = journalingPanelSummary(
      goal: goal,
      now: saturday,
      entries: entries,
    );

    // Then
    expect(summary.entryCount, 5);
    expect(summary.targetCount, 1);
    expect(summary.met, isTrue);
    expect(summary.loggedToday, isTrue);
  });

  test('Given an entry before startDate on an active goal, when summarized, then it is excluded from the count but still supplies mood', () {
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
    final summary = journalingPanelSummary(
      goal: goal,
      now: saturday,
      entries: entries,
    );

    // Then
    expect(summary.entryCount, 0);
    expect(summary.met, isFalse);
    expect(summary.loggedToday, isFalse);
    expect(summary.latestMood, 2);
  });

  test('Given an entry dated today before startDate, when summarized, then Today and mood still show', () {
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
    final summary = journalingPanelSummary(
      goal: goal,
      now: saturday,
      entries: entries,
    );

    // Then
    expect(summary.entryCount, 0);
    expect(summary.met, isFalse);
    expect(summary.loggedToday, isTrue);
    expect(summary.latestMood, 2);
  });

  test('Given today before startDate, when summarized, then the count is zero and the setting still shows', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 1,
      period: 'day',
      startDate: '2026-11-20',
    );

    // When
    final summary = journalingPanelSummary(
      goal: goal,
      now: saturday,
      entries: const [],
    );

    // Then
    expect(summary.setting, 'Journal once per day');
    expect(summary.unit, 'today');
    expect(summary.entryCount, 0);
    expect(summary.met, isFalse);
    expect(summary.loggedToday, isFalse);
    expect(summary.latestMood, isNull);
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
    final summary = journalingPanelSummary(
      goal: goal,
      now: saturday,
      entries: entries,
    );

    // Then
    expect(summary.latestMood, 5);
    expect(summary.entryCount, 2);
  });

  test('Given a monthly goal changed to weekly mid-week, when the panel is summarized, then entries before the change day are ignored', () {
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
    final entries = [
      _entry(
        localDateTime: '2026-11-08T09:00:00',
        createdAt: DateTime.utc(2026, 11, 8, 15),
        mood: 3,
      ),
      _entry(
        localDateTime: '2026-11-10T09:00:00',
        createdAt: DateTime.utc(2026, 11, 10, 15),
        mood: 3,
      ),
      _entry(
        localDateTime: '2026-11-11T09:00:00',
        createdAt: DateTime.utc(2026, 11, 11, 15),
        mood: 4,
      ),
    ];

    // When
    final summary = journalingPanelSummary(
      goal: goal,
      now: DateTime(2026, 11, 12, 12),
      entries: entries,
    );

    // Then
    expect(summary.setting, 'Journal 3 times per week');
    expect(summary.entryCount, 1);
    expect(summary.targetCount, 3);
    expect(summary.unit, 'this week');
    expect(summary.met, isFalse);
  });

  test('Given a daily goal changed to 20 per month on Nov 15, when the panel is summarized, then November counts entries since Nov 1', () {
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
        _entry(
          localDateTime: '2026-11-${day.toString().padLeft(2, '0')}T12:00:00',
          createdAt: DateTime.utc(2026, 11, day, 18),
          mood: 3,
        ),
    ];

    // When
    final summary = journalingPanelSummary(
      goal: goal,
      now: DateTime(2026, 11, 15, 12),
      entries: entries,
    );

    // Then
    expect(summary.setting, 'Journal 20 times per month');
    expect(summary.entryCount, 15);
    expect(summary.targetCount, 20);
    expect(summary.unit, 'this month');
  });
}
