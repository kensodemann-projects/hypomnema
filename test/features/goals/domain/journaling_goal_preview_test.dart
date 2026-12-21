import 'package:flutter_test/flutter_test.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal_preview.dart';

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

void main() {
  test('Given a daily goal with 12 November entries, when 20 per month is previewed on Nov 14, then the phone and desktop mock-up strings hold', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 1,
      period: 'day',
      startDate: '2026-11-01',
    );
    final entryDates = _days('2026-11-03', '2026-11-14');
    final now = DateTime(2026, 11, 14, 12);

    // When
    final phone = journalingGoalChangePreview(
      goal: goal,
      count: 20,
      period: JournalingPeriod.month,
      now: now,
      entryDates: entryDates,
      desktop: false,
    );
    final desktop = journalingGoalChangePreview(
      goal: goal,
      count: 20,
      period: JournalingPeriod.month,
      now: now,
      entryDates: entryDates,
      desktop: true,
    );

    // Then
    expect(
      phone,
      'Takes effect today. November will be judged against 20 per month, counting the 12 entries since Nov 1. Daily results through Nov 13 stay in history.',
    );
    expect(
      desktop,
      'Takes effect today. November will be judged against 20 per month, and the 12 entries you\'ve made since Nov 1 count toward it. Daily results through Nov 13 stay in your history.',
    );
  });

  test('Given a daily goal, when only the count changes, then today is judged against the new count', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 1,
      period: 'day',
      startDate: '2026-11-01',
    );

    // When
    final preview = journalingGoalChangePreview(
      goal: goal,
      count: 2,
      period: JournalingPeriod.day,
      now: DateTime(2026, 11, 14, 12),
      entryDates: const [],
      desktop: false,
    );

    // Then
    expect(
      preview,
      'Takes effect today. Today will be judged against 2 per day. Earlier days stay in history.',
    );
  });

  test('Given a weekly goal, when it changes to monthly on Tuesday Dec 1, then Nov 29–30 stays as an interrupted week', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 3,
      period: 'week',
      startDate: '2026-11-01',
    );

    // When
    final preview = journalingGoalChangePreview(
      goal: goal,
      count: 8,
      period: JournalingPeriod.month,
      now: DateTime(2026, 12, 1, 12),
      entryDates: const ['2026-11-29', '2026-11-30', '2026-12-01'],
      desktop: false,
    );

    // Then
    expect(
      preview,
      'Takes effect today. December will be judged against 8 per month, counting the 1 entry since Dec 1. Nov 29 – 30 stays as an interrupted week. Weekly results through Nov 30 stay in history.',
    );
  });

  test('Given a monthly goal changed to weekly on Nov 11, when weekly-to-daily is previewed on Nov 12, then the interrupted range starts on the change day', () {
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
    final preview = journalingGoalChangePreview(
      goal: goal,
      count: 3,
      period: JournalingPeriod.day,
      now: DateTime(2026, 11, 12, 12),
      entryDates: const [],
      desktop: false,
    );

    // Then
    expect(
      preview,
      'Takes effect today. Today will be judged against 3 per day, counting entries from Nov 12. Nov 11 stays in history as interrupted.',
    );
  });

  test('Given a weekly setting that starts Dec 2, when weekly-to-monthly is previewed that day, then Nov 29–30 is not leftover', () {
    // Given
    final goal = JournalingGoal.restore(
      count: 3,
      period: 'week',
      startDate: '2026-11-01',
      changes: [
        {'count': 20, 'period': 'month', 'effectiveDate': '2026-11-01'},
        {'count': 3, 'period': 'week', 'effectiveDate': '2026-12-02'},
      ],
    );

    // When
    final preview = journalingGoalChangePreview(
      goal: goal,
      count: 8,
      period: JournalingPeriod.month,
      now: DateTime(2026, 12, 2, 12),
      entryDates: const [],
      desktop: false,
    );

    // Then
    expect(
      preview,
      'Takes effect today. December will be judged against 8 per month, counting the 0 entries since Dec 1. Weekly results through Dec 1 stay in history.',
    );
  });
}
