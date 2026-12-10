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
  final parsed = DateTime(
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
