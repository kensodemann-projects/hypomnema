import 'package:hypomnema/features/goals/domain/calendar_period.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal_history.dart';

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

enum JournalingHistoryRowKind { period, marker }

/// One history row: a judged period, an interrupted range, or a change marker.
class JournalingHistoryRow {
  const JournalingHistoryRow({
    required this.primary,
    required this.secondary,
    required this.trailing,
    required this.verdict,
    this.kind = JournalingHistoryRowKind.period,
  });

  /// Whether this row is a period or a change marker.
  final JournalingHistoryRowKind kind;

  /// Period title, interrupted range, or marker sentence.
  final String primary;

  /// Verdict label, such as `Met`, `Missed`, or `In progress`.
  final String secondary;

  /// Count against the target, such as `1 of 1`.
  final String trailing;

  /// Verdict that produced [secondary]. Null on a marker.
  final PeriodVerdict? verdict;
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

  /// Periods and markers newest first, under the setting that judged each period.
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
/// [JournalingGoalView.history] is newest first, with a marker at each change
/// and interrupted ranges under the setting that judged them. Entries dated
/// before the goal's start still choose [JournalingGoalView.latestMood] and
/// [JournalingGoalView.loggedToday]. They do not count toward a period.
JournalingGoalView journalingGoalView({
  required JournalingGoal goal,
  required DateTime now,
  required List<JournalingGoalEntry> entries,
  bool desktop = false,
}) {
  final local = now.toLocal();
  final today = _formatDate(local);
  final entryDates = [
    for (final entry in entries) calendarDateFromDateTime(entry.localDateTime),
  ];
  final history = judgeJournalingGoalHistory(
    goal: goal,
    now: local,
    entryDates: entryDates,
  );
  final unit = _unit(goal.period);
  return JournalingGoalView(
    pillLabel: '${history.currentEntryCount} of ${goal.count} $unit',
    met: history.currentEntryCount >= goal.count,
    settingTitle: _settingTitle(goal),
    entryCount: history.currentEntryCount,
    targetCount: goal.count,
    unit: unit,
    currentStreakLabel: _streakLabel(history.currentStreak, goal.period),
    longestStreakLabel: _streakLabel(history.longestStreak, goal.period),
    latestMood: _latestMood(entries),
    loggedToday: entryDates.any((date) => date == today),
    history: _history(
      history: history,
      goal: goal,
      today: today,
      now: local,
      desktop: desktop,
    ),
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
  required JournalingGoalHistory history,
  required JournalingGoal goal,
  required String today,
  required DateTime now,
  required bool desktop,
}) {
  final rows = <JournalingHistoryRow>[];
  for (final item in history.items.reversed) {
    if (item.isMarker) {
      rows.add(
        JournalingHistoryRow(
          kind: JournalingHistoryRowKind.marker,
          primary: _markerPrimary(
            count: item.count,
            period: item.period,
            effectiveDate: item.effectiveDate!,
            nowYear: now.year,
          ),
          secondary: '',
          trailing: '',
          verdict: null,
        ),
      );
      continue;
    }
    final verdict = item.verdict!;
    if (verdict == PeriodVerdict.interrupted) {
      rows.add(
        JournalingHistoryRow(
          primary: _interruptedPrimary(
            startDate: item.startDate!,
            endDate: item.endDate!,
            count: item.count,
            period: item.period,
            nowYear: now.year,
            desktop: desktop,
          ),
          secondary: desktop
              ? 'Interrupted by change · neither met nor missed'
              : 'Interrupted by change',
          trailing: _entryTrailing(item.entryCount!),
          verdict: verdict,
        ),
      );
      continue;
    }
    final judged = JudgedPeriod(
      startDate: item.startDate!,
      endDate: item.endDate!,
      entryCount: item.entryCount!,
      verdict: verdict,
      current: item.current,
    );
    final secondary = _secondary(
      period: judged,
      goalStartDate: _partialStartDate(goal, item),
      nowYear: now.year,
    );
    if (secondary == null) {
      continue;
    }
    final previousSetting =
        item.count != goal.count || item.period != goal.period;
    rows.add(
      JournalingHistoryRow(
        primary: _periodPrimary(
          period: judged,
          kind: item.period,
          today: today,
          nowYear: now.year,
          suffix: previousSetting
              ? _settingSuffix(
                  count: item.count,
                  period: item.period,
                  desktop: desktop,
                )
              : null,
        ),
        secondary: secondary,
        trailing: '${item.entryCount} of ${item.count}',
        verdict: verdict,
      ),
    );
  }
  return rows;
}

String _markerPrimary({
  required int count,
  required JournalingPeriod period,
  required String effectiveDate,
  required int nowYear,
}) {
  final date = _monthDay(_parseDate(effectiveDate), nowYear);
  return 'Goal changed to ${_markerSetting(count, period)} on $date';
}

String _markerSetting(int count, JournalingPeriod period) {
  final periodWord = switch (period) {
    JournalingPeriod.day => 'day',
    JournalingPeriod.week => 'week',
    JournalingPeriod.month => 'month',
  };
  if (count == 1) {
    return 'once per $periodWord';
  }
  return '$count times per $periodWord';
}

String _interruptedPrimary({
  required String startDate,
  required String endDate,
  required int count,
  required JournalingPeriod period,
  required int nowYear,
  required bool desktop,
}) {
  final start = _parseDate(startDate);
  final end = _parseDate(endDate);
  final range = startDate == endDate
      ? _monthDay(start, nowYear)
      : _interruptedRange(start, end, nowYear, desktop);
  return '$range ${_longSetting(count, period)}';
}

String _interruptedRange(
  DateTime start,
  DateTime end,
  int nowYear,
  bool desktop,
) {
  if (start.year == end.year && start.month == end.month) {
    if (desktop) {
      return '${_monthDay(start, nowYear)} – ${_monthDay(end, nowYear)}';
    }
    final startLabel = _monthDay(start, nowYear);
    if (start.year == nowYear) {
      return '$startLabel – ${end.day}';
    }
    return '$startLabel – ${end.day}';
  }
  return '${_monthDay(start, nowYear)} – ${_monthDay(end, nowYear)}';
}

String _settingSuffix({
  required int count,
  required JournalingPeriod period,
  required bool desktop,
}) {
  if (desktop) {
    return _longSetting(count, period);
  }
  final short = switch (period) {
    JournalingPeriod.day => 'day',
    JournalingPeriod.week => 'wk',
    JournalingPeriod.month => 'mo',
  };
  return '($count/$short)';
}

String _longSetting(int count, JournalingPeriod period) {
  final periodWord = switch (period) {
    JournalingPeriod.day => 'day',
    JournalingPeriod.week => 'week',
    JournalingPeriod.month => 'month',
  };
  return '($count per $periodWord)';
}

String _entryTrailing(int count) {
  if (count == 1) {
    return '1 entry';
  }
  return '$count entries';
}

String? _secondary({
  required JudgedPeriod period,
  required String goalStartDate,
  required int nowYear,
}) {
  return switch (period.verdict) {
    PeriodVerdict.met when period.current => 'Met · in progress',
    PeriodVerdict.met => 'Met',
    PeriodVerdict.missed => 'Missed',
    PeriodVerdict.inProgress => 'In progress',
    PeriodVerdict.partial => _partialSecondary(goalStartDate, nowYear),
    PeriodVerdict.interrupted => null,
  };
}

String _partialStartDate(JournalingGoal goal, JournalingHistoryItem item) {
  var startDate = goal.startDate;
  for (final change in goal.changes) {
    if (change.count != item.count || change.period != item.period) {
      continue;
    }
    if (change.effectiveDate.compareTo(item.startDate!) > 0 &&
        change.effectiveDate.compareTo(item.endDate!) <= 0) {
      startDate = change.effectiveDate;
    }
  }
  return startDate;
}

String _partialSecondary(String startDate, int nowYear) {
  final start = _parseDate(startDate);
  final weekday = _weekdayAbbreviations[start.weekday - 1];
  return 'Partial · started $weekday, ${_monthDay(start, nowYear)}';
}

String _periodPrimary({
  required JudgedPeriod period,
  required JournalingPeriod kind,
  required String today,
  required int nowYear,
  required String? suffix,
}) {
  final title = _primary(
    period: period,
    kind: kind,
    today: today,
    nowYear: nowYear,
  );
  if (suffix == null) {
    return title;
  }
  return '$title $suffix';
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
