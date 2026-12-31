import 'package:hypomnema/features/goals/domain/calendar_period.dart';
import 'package:hypomnema/features/goals/domain/frequency_goal.dart';
import 'package:hypomnema/features/goals/domain/tracking_entry.dart';

class FrequencyGoalProgress {
  const FrequencyGoalProgress({
    required this.status,
    required this.periods,
    required this.currentStreak,
    required this.longestStreak,
    required this.currentPeriodEntryCount,
    required this.loggedToday,
  });

  final FrequencyGoalStatus status;
  final List<JudgedPeriod> periods;
  final int currentStreak;
  final int longestStreak;
  final int currentPeriodEntryCount;
  final bool loggedToday;
}

/// Period results, streaks, current-period count, and Today for [goal] at [now].
FrequencyGoalProgress frequencyGoalProgress({
  required FrequencyGoal goal,
  required DateTime now,
  required List<TrackingEntry> entries,
}) {
  final local = now.toLocal();
  final today = _formatLocalDate(local);
  final entryDates = [
    for (final entry in entries) calendarDateFromDateTime(entry.localDateTime),
  ];
  final judgment = judgeCalendarPeriods(
    count: goal.count,
    period: goal.period,
    startDate: goal.startDate,
    now: now,
    entryDates: entryDates,
  );
  var currentPeriodEntryCount = 0;
  for (final period in judgment.periods) {
    if (period.current) {
      currentPeriodEntryCount = period.entryCount;
      break;
    }
  }
  return FrequencyGoalProgress(
    status: goal.statusAt(now),
    periods: judgment.periods,
    currentStreak: judgment.currentStreak,
    longestStreak: judgment.longestStreak,
    currentPeriodEntryCount: currentPeriodEntryCount,
    loggedToday: entryDates.any((date) => date == today),
  );
}

String _formatLocalDate(DateTime local) {
  String two(int value) => value.toString().padLeft(2, '0');
  final year = local.year.toString().padLeft(4, '0');
  return '$year-${two(local.month)}-${two(local.day)}';
}
