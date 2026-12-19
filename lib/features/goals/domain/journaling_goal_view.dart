import 'package:hypomnema/features/goals/domain/calendar_period.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal.dart';

/// One journal entry's facts for journaling-goal progress.
class JournalingGoalEntry {
  const JournalingGoalEntry({
    required this.localDateTime,
    required this.createdAt,
    required this.mood,
  });

  /// Wall-clock time of the entry, `YYYY-MM-DDTHH:MM:SS` with no timezone.
  final String localDateTime;

  /// Instant the entry was created.
  final DateTime createdAt;

  /// Mood from 1 through 5.
  final int mood;
}

/// One history period under the current setting.
class JournalingHistoryRow {
  const JournalingHistoryRow({
    required this.primary,
    required this.secondary,
    required this.trailing,
    required this.verdict,
  });

  /// Period title, such as `Today, Nov 14` or `Week of Nov 8`.
  final String primary;

  /// Verdict label, such as `Met`, `Missed`, or `In progress`.
  final String secondary;

  /// Count against the target, such as `1 of 1`.
  final String trailing;

  /// Verdict that produced [secondary].
  final PeriodVerdict verdict;
}

/// Presentation copy for the journaling goal pill and Journaling Goal page.
class JournalingGoalView {
  const JournalingGoalView({
    required this.pillLabel,
    required this.met,
    required this.settingTitle,
    required this.entryCount,
    required this.targetCount,
    required this.unit,
    required this.currentStreakLabel,
    required this.longestStreakLabel,
    required this.latestMood,
    required this.loggedToday,
    required this.history,
  });

  /// Current-period progress and unit, such as `1 of 1 today`.
  final String pillLabel;

  /// Whether the current period has reached the target count.
  final bool met;

  /// Short setting title, such as `Once per day` or `4 times per week`.
  final String settingTitle;

  /// Entries in the current period that count toward the goal.
  final int entryCount;

  /// Target count for the current period.
  final int targetCount;

  /// Current-period unit: `today`, `this week`, or `this month`.
  final String unit;

  /// Current streak of met periods, such as `7 days`.
  final String currentStreakLabel;

  /// Longest streak of met periods, such as `7 days`.
  final String longestStreakLabel;

  /// Mood of the latest entry, or `null` when there are no entries.
  final int? latestMood;

  /// Whether any entry is dated on the local calendar day of now.
  final bool loggedToday;

  /// Periods under the current setting, newest first.
  final List<JournalingHistoryRow> history;
}

/// Number of history periods in the first view, and in each later page.
const int journalingHistoryPageSize = 14;

/// The history rows revealed so far, and whether older periods remain.
class JournalingHistorySlice {
  const JournalingHistorySlice({required this.rows, required this.hasOlder});

  /// Revealed history rows, newest first.
  final List<JournalingHistoryRow> rows;

  /// Whether another page of older periods remains.
  final bool hasOlder;
}

/// Builds the pill, setting, streaks, mood, and history for [goal] at [now].
///
/// The pill count and unit match the dashboard's current period.
/// [JournalingGoalView.history] is newest first under the current setting
/// only. Change markers and interrupted periods are omitted. Entries dated
/// before the goal's start still choose [JournalingGoalView.latestMood] and
/// [JournalingGoalView.loggedToday]. They do not count toward a period.
JournalingGoalView journalingGoalView({
  required JournalingGoal goal,
  required DateTime now,
  required List<JournalingGoalEntry> entries,
}) {
  final local = now.toLocal();
  final today = _formatDate(local);
  final entryDates = [
    for (final entry in entries) calendarDateFromDateTime(entry.localDateTime),
  ];
  final judgment = judgeCalendarPeriods(
    count: goal.count,
    period: goal.period,
    startDate: goal.startDate,
    now: local,
    entryDates: entryDates,
  );
  JudgedPeriod? current;
  for (final period in judgment.periods) {
    if (period.current) {
      current = period;
      break;
    }
  }
  final entryCount = current?.entryCount ?? 0;
  final unit = _unit(goal.period);
  return JournalingGoalView(
    pillLabel: '$entryCount of ${goal.count} $unit',
    met: entryCount >= goal.count,
    settingTitle: _settingTitle(goal),
    entryCount: entryCount,
    targetCount: goal.count,
    unit: unit,
    currentStreakLabel: _streakLabel(judgment.currentStreak, goal.period),
    longestStreakLabel: _streakLabel(judgment.longestStreak, goal.period),
    latestMood: _latestMood(entries),
    loggedToday: entryDates.any((date) => date == today),
    history: _history(judgment: judgment, goal: goal, today: today, now: local),
  );
}

/// Returns the newest [history] rows through [pages] of [journalingHistoryPageSize].
///
/// Pass `1` for the first view. [JournalingHistorySlice.hasOlder] is false
/// when every row is included. A [pages] value below 1 includes no rows.
JournalingHistorySlice journalingHistorySlice(
  List<JournalingHistoryRow> history, {
  required int pages,
}) {
  final limit = pages < 1 ? 0 : pages * journalingHistoryPageSize;
  final count = limit < history.length ? limit : history.length;
  return JournalingHistorySlice(
    rows: history.sublist(0, count),
    hasOlder: count < history.length,
  );
}

String _settingTitle(JournalingGoal goal) {
  final periodWord = switch (goal.period) {
    JournalingPeriod.day => 'day',
    JournalingPeriod.week => 'week',
    JournalingPeriod.month => 'month',
  };
  if (goal.count == 1) {
    return 'Once per $periodWord';
  }
  return '${goal.count} times per $periodWord';
}

String _unit(JournalingPeriod period) {
  return switch (period) {
    JournalingPeriod.day => 'today',
    JournalingPeriod.week => 'this week',
    JournalingPeriod.month => 'this month',
  };
}

String _streakLabel(int count, JournalingPeriod period) {
  final word = switch (period) {
    JournalingPeriod.day => count == 1 ? 'day' : 'days',
    JournalingPeriod.week => count == 1 ? 'week' : 'weeks',
    JournalingPeriod.month => count == 1 ? 'month' : 'months',
  };
  return '$count $word';
}

int? _latestMood(List<JournalingGoalEntry> entries) {
  if (entries.isEmpty) {
    return null;
  }
  var latest = entries.first;
  for (final entry in entries.skip(1)) {
    final createdCompare = entry.createdAt.compareTo(latest.createdAt);
    if (createdCompare > 0 ||
        (createdCompare == 0 &&
            entry.localDateTime.compareTo(latest.localDateTime) > 0)) {
      latest = entry;
    }
  }
  return latest.mood;
}

List<JournalingHistoryRow> _history({
  required CalendarJudgment judgment,
  required JournalingGoal goal,
  required String today,
  required DateTime now,
}) {
  final rows = <JournalingHistoryRow>[];
  for (final period in judgment.periods.reversed) {
    final secondary = _secondary(period: period, goal: goal, nowYear: now.year);
    if (secondary == null) {
      continue;
    }
    rows.add(
      JournalingHistoryRow(
        primary: _primary(
          period: period,
          kind: goal.period,
          today: today,
          nowYear: now.year,
        ),
        secondary: secondary,
        trailing: '${period.entryCount} of ${goal.count}',
        verdict: period.verdict,
      ),
    );
  }
  return rows;
}

String? _secondary({
  required JudgedPeriod period,
  required JournalingGoal goal,
  required int nowYear,
}) {
  return switch (period.verdict) {
    PeriodVerdict.met when period.current => 'Met · in progress',
    PeriodVerdict.met => 'Met',
    PeriodVerdict.missed => 'Missed',
    PeriodVerdict.inProgress => 'In progress',
    PeriodVerdict.partial => _partialSecondary(goal.startDate, nowYear),
    PeriodVerdict.interrupted => null,
  };
}

String _partialSecondary(String startDate, int nowYear) {
  final start = _parseDate(startDate);
  final weekday = _weekdayAbbreviations[start.weekday - 1];
  return 'Partial · started $weekday, ${_monthDay(start, nowYear)}';
}

String _primary({
  required JudgedPeriod period,
  required JournalingPeriod kind,
  required String today,
  required int nowYear,
}) {
  final start = _parseDate(period.startDate);
  return switch (kind) {
    JournalingPeriod.day => _dayPrimary(start, today, nowYear),
    JournalingPeriod.week => 'Week of ${_monthDay(start, nowYear)}',
    JournalingPeriod.month => _monthPrimary(start, nowYear),
  };
}

String _dayPrimary(DateTime day, String today, int nowYear) {
  final date = _monthDay(day, nowYear);
  if (_formatDate(day) == today) {
    return 'Today, $date';
  }
  final weekday = _weekdayAbbreviations[day.weekday - 1];
  return '$weekday, $date';
}

String _monthPrimary(DateTime first, int nowYear) {
  final name = _months[first.month - 1];
  if (first.year == nowYear) {
    return name;
  }
  return '$name ${first.year}';
}

String _monthDay(DateTime date, int nowYear) {
  final month = _monthAbbreviations[date.month - 1];
  if (date.year == nowYear) {
    return '$month ${date.day}';
  }
  return '$month ${date.day}, ${date.year}';
}

DateTime _parseDate(String value) {
  return DateTime(
    int.parse(value.substring(0, 4)),
    int.parse(value.substring(5, 7)),
    int.parse(value.substring(8, 10)),
  );
}

String _formatDate(DateTime local) {
  String two(int value) => value.toString().padLeft(2, '0');
  final year = local.year.toString().padLeft(4, '0');
  return '$year-${two(local.month)}-${two(local.day)}';
}

const _weekdayAbbreviations = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

const _monthAbbreviations = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
