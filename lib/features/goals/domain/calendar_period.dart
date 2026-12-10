import 'package:hypomnema/features/goals/domain/journaling_goal.dart';

/// Returns the leading `YYYY-MM-DD` of a stored local wall-clock datetime.
String calendarDateFromLocalDateTime(String localDateTime) {
  return localDateTime.substring(0, 10);
}

/// An inclusive calendar period bounded by local `YYYY-MM-DD` dates.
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
  final parts = date.split('-');
  final year = int.parse(parts[0]);
  final month = int.parse(parts[1]);
  final day = int.parse(parts[2]);
  final local = DateTime(year, month, day);

  switch (period) {
    case JournalingPeriod.day:
      return CalendarPeriod(startDate: date, endDate: date);
    case JournalingPeriod.week:
      final sunday = DateTime(
        local.year,
        local.month,
        local.day - (local.weekday % 7),
      );
      final saturday = DateTime(sunday.year, sunday.month, sunday.day + 6);
      return CalendarPeriod(
        startDate: _formatLocalDate(sunday),
        endDate: _formatLocalDate(saturday),
      );
    case JournalingPeriod.month:
      final first = DateTime(local.year, local.month, 1);
      final last = DateTime(local.year, local.month + 1, 0);
      return CalendarPeriod(
        startDate: _formatLocalDate(first),
        endDate: _formatLocalDate(last),
      );
  }
}

String _formatLocalDate(DateTime local) {
  String two(int value) => value.toString().padLeft(2, '0');
  final year = local.year.toString().padLeft(4, '0');
  return '$year-${two(local.month)}-${two(local.day)}';
}
