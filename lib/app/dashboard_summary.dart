import 'package:hypomnema/features/goals/domain/calendar_period.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal.dart';

class DashboardEntry {
  const DashboardEntry({
    required this.localDateTime,
    required this.createdAt,
    required this.mood,
  });

  final String localDateTime;
  final DateTime createdAt;
  final int mood;
}

class DashboardHeader {
  const DashboardHeader({required this.phone, required this.desktop});

  final String phone;
  final String desktop;
}

class JournalingPanelSummary {
  const JournalingPanelSummary({
    required this.setting,
    required this.entryCount,
    required this.targetCount,
    required this.unit,
    required this.met,
    required this.loggedToday,
    required this.latestMood,
  });

  final String setting;
  final int entryCount;
  final int targetCount;
  final String unit;
  final bool met;
  final bool loggedToday;
  final int? latestMood;
}

DashboardHeader dashboardHeader({required DateTime now}) {
  final local = now.toLocal();
  final date = _formatDate(local);
  final week = calendarPeriodContaining(
    date: date,
    period: JournalingPeriod.week,
  );
  final sunday = _parseDate(week.startDate);
  final saturday = _parseDate(week.endDate);
  final weekLabel = _weekOfLabel(sunday: sunday, saturday: saturday);
  return DashboardHeader(
    phone:
        '${_weekdayAbbreviations[local.weekday - 1]}, '
        '${_monthAbbreviations[local.month - 1]} ${local.day} · $weekLabel',
    desktop:
        '${_weekdays[local.weekday - 1]}, '
        '${_months[local.month - 1]} ${local.day} · $weekLabel',
  );
}

JournalingPanelSummary journalingPanelSummary({
  required JournalingGoal goal,
  required DateTime now,
  required List<DashboardEntry> entries,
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
  final loggedToday = entryDates.any((date) => date == today);
  return JournalingPanelSummary(
    setting: _setting(goal),
    entryCount: entryCount,
    targetCount: goal.count,
    unit: _unit(goal.period),
    met: entryCount >= goal.count,
    loggedToday: loggedToday,
    latestMood: _latestMood(entries),
  );
}

String _setting(JournalingGoal goal) {
  final periodWord = switch (goal.period) {
    JournalingPeriod.day => 'day',
    JournalingPeriod.week => 'week',
    JournalingPeriod.month => 'month',
  };
  if (goal.count == 1) {
    return 'Journal once per $periodWord';
  }
  return 'Journal ${goal.count} times per $periodWord';
}

String _unit(JournalingPeriod period) {
  return switch (period) {
    JournalingPeriod.day => 'today',
    JournalingPeriod.week => 'this week',
    JournalingPeriod.month => 'this month',
  };
}

int? _latestMood(List<DashboardEntry> entries) {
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

String _weekOfLabel({required DateTime sunday, required DateTime saturday}) {
  final sameMonth =
      sunday.year == saturday.year && sunday.month == saturday.month;
  final sameYear = sunday.year == saturday.year;
  final sundayMonth = _monthAbbreviations[sunday.month - 1];
  final saturdayMonth = _monthAbbreviations[saturday.month - 1];
  if (sameMonth) {
    return 'Week of $sundayMonth ${sunday.day}–${saturday.day}';
  }
  if (sameYear) {
    return 'Week of $sundayMonth ${sunday.day}–$saturdayMonth ${saturday.day}';
  }
  return 'Week of $sundayMonth ${sunday.day}, ${sunday.year}'
      '–$saturdayMonth ${saturday.day}, ${saturday.year}';
}

DateTime _parseDate(String value) {
  final year = int.parse(value.substring(0, 4));
  final month = int.parse(value.substring(5, 7));
  final day = int.parse(value.substring(8, 10));
  return DateTime(year, month, day);
}

String _formatDate(DateTime local) {
  String two(int value) => value.toString().padLeft(2, '0');
  final year = local.year.toString().padLeft(4, '0');
  return '$year-${two(local.month)}-${two(local.day)}';
}

const _weekdayAbbreviations = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

const _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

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
