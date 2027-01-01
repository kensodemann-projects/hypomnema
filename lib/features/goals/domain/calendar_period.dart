import 'package:hypomnema/features/goals/domain/calendar_date.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal.dart';

class InvalidCalendarDateException implements Exception {
  const InvalidCalendarDateException();

  @override
  String toString() => 'Invalid calendar date.';
}

/// Returns the leading `YYYY-MM-DD` of a wall-clock datetime.
String calendarDateFromDateTime(String dt) {
  if (!isStoredLocalDateTime(dt)) {
    throw const InvalidCalendarDateException();
  }
  return dt.substring(0, 10);
}

/// An inclusive calendar period bounded by `YYYY-MM-DD` dates.
class CalendarPeriod {
  const CalendarPeriod({required this.startDate, required this.endDate});

  final String startDate;
  final String endDate;
}

/// Returns the inclusive day, week, or month that contains [date].
CalendarPeriod calendarPeriodContaining({
  required String date,
  required JournalingPeriod period,
}) {
  final dt = _parseDate(date);

  switch (period) {
    case JournalingPeriod.day:
      return CalendarPeriod(startDate: date, endDate: date);
    case JournalingPeriod.week:
      final sunday = DateTime(dt.year, dt.month, dt.day - (dt.weekday % 7));
      final saturday = DateTime(sunday.year, sunday.month, sunday.day + 6);
      return CalendarPeriod(
        startDate: formatCalendarDate(sunday),
        endDate: formatCalendarDate(saturday),
      );
    case JournalingPeriod.month:
      final first = DateTime(dt.year, dt.month, 1);
      final last = DateTime(dt.year, dt.month + 1, 0);
      return CalendarPeriod(
        startDate: formatCalendarDate(first),
        endDate: formatCalendarDate(last),
      );
  }
}

enum PeriodVerdict { met, missed, partial, inProgress, interrupted }

class JudgedPeriod {
  const JudgedPeriod({
    required this.startDate,
    required this.endDate,
    required this.entryCount,
    required this.verdict,
    required this.current,
  });

  final String startDate;
  final String endDate;
  final int entryCount;
  final PeriodVerdict verdict;
  final bool current;
}

class CalendarJudgment {
  const CalendarJudgment({
    required this.periods,
    required this.currentStreak,
    required this.longestStreak,
  });

  final List<JudgedPeriod> periods;
  final int currentStreak;
  final int longestStreak;
}

/// Judges each calendar period from [startDate] through the local day of [now].
CalendarJudgment judgeCalendarPeriods({
  required int count,
  required JournalingPeriod period,
  required String startDate,
  required DateTime now,
  required List<String> entryDates,
  Set<String> interruptedPeriodStarts = const {},
}) {
  if (count < 1) {
    throw const InvalidJournalingGoalException();
  }

  final today = formatCalendarDate(now.toLocal());
  final goalStart = formatCalendarDate(_parseDate(startDate));
  if (today.compareTo(goalStart) < 0) {
    return const CalendarJudgment(
      periods: [],
      currentStreak: 0,
      longestStreak: 0,
    );
  }

  final dates = [
    for (final date in entryDates) formatCalendarDate(_parseDate(date)),
  ];

  final currentBounds = calendarPeriodContaining(date: today, period: period);
  var bounds = calendarPeriodContaining(date: goalStart, period: period);
  final periods = <JudgedPeriod>[];
  var isFirst = true;

  while (true) {
    final isCurrent = bounds.startDate == currentBounds.startDate;
    final entryCount = _countEntries(
      entryDates: dates,
      goalStartDate: goalStart,
      period: bounds,
    );
    var verdict = _verdict(
      count: count,
      entryCount: entryCount,
      current: isCurrent,
      first: isFirst,
      goalStartDate: goalStart,
      periodStartDate: bounds.startDate,
    );
    if (interruptedPeriodStarts.contains(bounds.startDate)) {
      verdict = PeriodVerdict.interrupted;
    }
    periods.add(
      JudgedPeriod(
        startDate: bounds.startDate,
        endDate: bounds.endDate,
        entryCount: entryCount,
        verdict: verdict,
        current: isCurrent,
      ),
    );
    if (isCurrent) {
      break;
    }
    final end = _parseDate(bounds.endDate);
    final nextDay = DateTime(end.year, end.month, end.day + 1);
    bounds = calendarPeriodContaining(
      date: formatCalendarDate(nextDay),
      period: period,
    );
    isFirst = false;
  }

  final streaks = _streaks(periods);
  return CalendarJudgment(
    periods: periods,
    currentStreak: streaks.current,
    longestStreak: streaks.longest,
  );
}

({int current, int longest}) _streaks(List<JudgedPeriod> periods) {
  var running = 0;
  var longest = 0;
  for (final period in periods) {
    switch (period.verdict) {
      case PeriodVerdict.met:
        running += 1;
        if (running > longest) {
          longest = running;
        }
      case PeriodVerdict.missed:
        running = 0;
      case PeriodVerdict.partial:
      case PeriodVerdict.inProgress:
      case PeriodVerdict.interrupted:
        break;
    }
  }
  return (current: running, longest: longest);
}

int _countEntries({
  required List<String> entryDates,
  required String goalStartDate,
  required CalendarPeriod period,
}) {
  var count = 0;
  for (final date in entryDates) {
    if (date.compareTo(goalStartDate) < 0) {
      continue;
    }
    if (date.compareTo(period.startDate) < 0) {
      continue;
    }
    if (date.compareTo(period.endDate) > 0) {
      continue;
    }
    count += 1;
  }
  return count;
}

PeriodVerdict _verdict({
  required int count,
  required int entryCount,
  required bool current,
  required bool first,
  required String goalStartDate,
  required String periodStartDate,
}) {
  if (entryCount >= count) {
    return PeriodVerdict.met;
  }
  if (current) {
    return PeriodVerdict.inProgress;
  }
  if (first && goalStartDate.compareTo(periodStartDate) > 0) {
    return PeriodVerdict.partial;
  }
  return PeriodVerdict.missed;
}

final _dateExp = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

DateTime _parseDate(String value) {
  if (!isCalendarDate(value)) {
    throw const InvalidCalendarDateException();
  }
  final match = _dateExp.firstMatch(value)!;
  return DateTime(
    int.parse(match[1]!),
    int.parse(match[2]!),
    int.parse(match[3]!),
  );
}
