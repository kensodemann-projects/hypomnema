import 'package:flutter_test/flutter_test.dart';
import 'package:hypomnema/features/journal/domain/mood_trend.dart';

import '../../../helpers/journal_entry_fixture.dart';

void main() {
  final now = DateTime(2026, 3, 15, 12);

  test('Given two moods that average halfway, when daily points are built, then the mood rounds half away from zero', () {
    final entries = [
      journalEntryFixture(localDateTime: '2026-03-15T10:00:00', mood: 1),
      journalEntryFixture(localDateTime: '2026-03-15T20:00:00', mood: 2),
    ];

    final trend = computeMoodTrend(
      entries: entries,
      now: now,
      range: MoodTrendRange.days30,
    );

    expect(trend.points.single.mood, 2);

    final roundedUp = computeMoodTrend(
      entries: [
        journalEntryFixture(localDateTime: '2026-03-14T10:00:00', mood: 2),
        journalEntryFixture(localDateTime: '2026-03-14T20:00:00', mood: 3),
      ],
      now: now,
      range: MoodTrendRange.days30,
    );
    expect(roundedUp.points.single.mood, 3);
  });

  test('Given a private entry, when the trend is computed, then it affects the average and entry count', () {
    final entries = [
      journalEntryFixture(
        localDateTime: '2026-03-15T10:00:00',
        mood: 5,
        private: true,
      ),
      journalEntryFixture(localDateTime: '2026-03-14T10:00:00', mood: 1),
    ];

    final trend = computeMoodTrend(
      entries: entries,
      now: now,
      range: MoodTrendRange.days30,
    );

    expect(trend.summary.entryCount, 2);
    expect(trend.summary.averageMood, 3);
    expect(trend.points.map((p) => p.mood), [1, 5]);
  });

  test('Given daily points six versus seven empty days apart, when lines are built, then only the shorter gap stays connected', () {
    final sixGap = computeMoodTrend(
      entries: [
        journalEntryFixture(localDateTime: '2026-03-01T10:00:00', mood: 3),
        journalEntryFixture(localDateTime: '2026-03-08T10:00:00', mood: 3),
      ],
      now: now,
      range: MoodTrendRange.days30,
    );
    expect(sixGap.connectToNext.first, isTrue);

    final sevenGap = computeMoodTrend(
      entries: [
        journalEntryFixture(localDateTime: '2026-03-01T10:00:00', mood: 3),
        journalEntryFixture(localDateTime: '2026-03-10T10:00:00', mood: 3),
      ],
      now: now,
      range: MoodTrendRange.days30,
    );
    expect(sevenGap.connectToNext.first, isFalse);
  });

  test('Given weekly points with empty days inside weeks versus a missing week, when lines are built, then adjacent weeks connect and a skipped week breaks', () {
    final sparseWeeks = computeMoodTrend(
      entries: [
        journalEntryFixture(localDateTime: '2026-03-01T10:00:00', mood: 4),
        journalEntryFixture(localDateTime: '2026-03-14T10:00:00', mood: 2),
      ],
      now: now,
      range: MoodTrendRange.days90,
    );
    expect(sparseWeeks.points.length, 2);
    expect(sparseWeeks.points.map((p) => p.date), [
      DateTime(2026, 3, 1),
      DateTime(2026, 3, 8),
    ]);
    expect(sparseWeeks.connectToNext.first, isTrue);

    final missingWeek = computeMoodTrend(
      entries: [
        journalEntryFixture(localDateTime: '2026-03-01T10:00:00', mood: 4),
        journalEntryFixture(localDateTime: '2026-03-15T10:00:00', mood: 2),
        journalEntryFixture(localDateTime: '2026-03-22T10:00:00', mood: 5),
      ],
      now: DateTime(2026, 3, 22, 12),
      range: MoodTrendRange.days90,
    );
    expect(missingWeek.points.length, 3);
    expect(missingWeek.connectToNext, [false, true, false]);
  });

  test('Given a weekly range whose first Sunday is before the day before rangeStart, when bounds are built, then axisStart is that Sunday', () {
    final yearEnd = DateTime(2026, 11, 14, 12);
    final trend = computeMoodTrend(
      entries: [
        journalEntryFixture(localDateTime: '2025-11-16T10:00:00', mood: 3),
      ],
      now: yearEnd,
      range: MoodTrendRange.year1,
    );

    expect(trend.bounds.rangeStart, DateTime(2025, 11, 15));
    expect(trend.bounds.axisStart, DateTime(2025, 11, 9));
    expect(trend.points.single.date, DateTime(2025, 11, 16));
  });

  test('Given entries on both sides of the range edge in the same week, when the weekly point is built, then only in-range moods count', () {
    final nowEdge = DateTime(2025, 12, 15, 12);
    final entries = [
      journalEntryFixture(localDateTime: '2025-09-15T10:00:00', mood: 1),
      journalEntryFixture(localDateTime: '2025-09-18T10:00:00', mood: 5),
    ];

    final trend = computeMoodTrend(
      entries: entries,
      now: nowEdge,
      range: MoodTrendRange.days90,
    );

    expect(trend.points.single.mood, 5);
    expect(trend.summary.entryCount, 1);
  });

  test('Given a 30-day range and scattered entries, when the trend is computed, then summaries and axis bounds match the contract', () {
    final entries = [
      journalEntryFixture(localDateTime: '2026-03-15T10:00:00', mood: 4),
      journalEntryFixture(localDateTime: '2026-03-10T10:00:00', mood: 2),
      journalEntryFixture(localDateTime: '2026-02-10T10:00:00', mood: 1),
    ];

    final trend = computeMoodTrend(
      entries: entries,
      now: now,
      range: MoodTrendRange.days30,
    );

    expect(trend.bounds.rangeEnd, DateTime(2026, 3, 15));
    expect(trend.bounds.rangeStart, DateTime(2026, 2, 14));
    expect(trend.bounds.axisStart, DateTime(2026, 2, 13));
    expect(trend.bounds.axisEnd, DateTime(2026, 3, 16));
    expect(trend.summary.entryCount, 2);
    expect(trend.summary.periodsWithEntry, 2);
    expect(trend.summary.averageMood, 3);
    expect(trend.points.map((p) => p.date), [
      DateTime(2026, 3, 10),
      DateTime(2026, 3, 15),
    ]);
  });

  test('Given a selected day or week, when entries are listed, then only in-range moods are returned newest first', () {
    final entries = [
      journalEntryFixture(localDateTime: '2026-03-15T08:00:00', mood: 4),
      journalEntryFixture(localDateTime: '2026-03-15T20:00:00', mood: 5),
      journalEntryFixture(localDateTime: '2026-03-12T10:00:00', mood: 2),
      journalEntryFixture(localDateTime: '2026-03-09T10:00:00', mood: 1),
    ];

    final dayEntries = moodTrendEntriesForDay(
      entries: entries,
      now: now,
      range: MoodTrendRange.days30,
      day: DateTime(2026, 3, 15),
    );
    expect(dayEntries.map((e) => e.localDateTime), [
      '2026-03-15T20:00:00',
      '2026-03-15T08:00:00',
    ]);

    final weekEntries = moodTrendEntriesForWeek(
      entries: entries,
      now: now,
      range: MoodTrendRange.days90,
      weekSunday: DateTime(2026, 3, 8),
    );
    expect(weekEntries.map((e) => e.localDateTime), [
      '2026-03-12T10:00:00',
      '2026-03-09T10:00:00',
    ]);
  });
}
