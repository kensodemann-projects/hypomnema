String _twoDigit(int value) => value.toString().padLeft(2, '0');

/// Formats the calendar day of a local [DateTime] as `YYYY-MM-DD`.
String formatCalendarDate(DateTime local) {
  final year = local.year.toString().padLeft(4, '0');
  return '$year-${_twoDigit(local.month)}-${_twoDigit(local.day)}';
}

final _storedLocalDate = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

/// Whether [value] is a real calendar day in `YYYY-MM-DD` form.
bool isCalendarDate(String value) {
  final match = _storedLocalDate.firstMatch(value);
  if (match == null) {
    return false;
  }
  final parsed = DateTime(
    int.parse(match[1]!),
    int.parse(match[2]!),
    int.parse(match[3]!),
  );
  return formatCalendarDate(parsed) == value;
}

final _storedLocalDateTime = RegExp(
  r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})$',
);

/// Formats wall-clock fields as `YYYY-MM-DDTHH:MM:SS` with no timezone.
String formatStoredLocalDateTime(DateTime local) {
  final year = local.year.toString().padLeft(4, '0');
  return '$year-${_twoDigit(local.month)}-${_twoDigit(local.day)}'
      'T${_twoDigit(local.hour)}:${_twoDigit(local.minute)}:${_twoDigit(local.second)}';
}

/// Whether [value] round-trips as a stored wall-clock datetime string.
bool isStoredLocalDateTime(String value) {
  final match = _storedLocalDateTime.firstMatch(value);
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
  return formatStoredLocalDateTime(parsed) == value;
}
