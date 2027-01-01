import 'package:hypomnema/features/goals/domain/journaling_goal.dart';

class InvalidCalendarDateException implements Exception {
  const InvalidCalendarDateException();

  @override
  String toString() => 'Invalid calendar date.';
}

/// Returns the leading `YYYY-MM-DD` of a wall-clock datetime.
String calendarDateFromDateTime(String dt) {
  if (!_isDateTime(dt)) {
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
        startDate: _formatDate(sunday),
        endDate: _formatDate(saturday),
      );
    case JournalingPeriod.month:
      final first = DateTime(dt.year, dt.month, 1);
      final last = DateTime(dt.year, dt.month + 1, 0);
      return CalendarPeriod(
        startDate: _formatDate(first),
        endDate: _formatDate(last),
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

  final today = _formatDate(now.toLocal());
  final goalStart = _formatDate(_parseDate(startDate));
  if (today.compareTo(goalStart) < 0) {
    return const CalendarJudgment(
      periods: [],
      currentStreak: 0,
      longestStreak: 0,
    );
  }

  final dates = [for (final date in entryDates) _formatDate(_parseDate(date))];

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
      date: _formatDate(nextDay),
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

final _dateTimeExp = RegExp(
  r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})$',
);

DateTime _parseDate(String value) {
  final match = _dateExp.firstMatch(value);
  if (match == null) {
    throw const InvalidCalendarDateException();
  }
  final parsed = DateTime(
    int.parse(match[1]!),
    int.parse(match[2]!),
    int.parse(match[3]!),
  );
  if (_formatDate(parsed) != value) {
    throw const InvalidCalendarDateException();
  }
  return parsed;
}

bool _isDateTime(String value) {
  final match = _dateTimeExp.firstMatch(value);
  if (match == null) {
    return false;
  }
  final parsed = DateTime.utc(
    int.parse(match[1]!),
    int.parse(match[2]!),
    int.parse(match[3]!),
    int.parse(match[4]!),
    int.parse(match[5]!),
    int.parse(match[6]!),
  );
  return _formatDateTime(parsed) == value;
}

String _formatDate(DateTime dt) {
  String two(int value) => value.toString().padLeft(2, '0');
  final year = dt.year.toString().padLeft(4, '0');
  return '$year-${two(dt.month)}-${two(dt.day)}';
}

String _formatDateTime(DateTime dt) {
  String two(int value) => value.toString().padLeft(2, '0');
  final year = dt.year.toString().padLeft(4, '0');
  return '$year-${two(dt.month)}-${two(dt.day)}'
      'T${two(dt.hour)}:${two(dt.minute)}:${two(dt.second)}';
}
