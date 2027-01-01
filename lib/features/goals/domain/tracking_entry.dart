class InvalidTrackingEntryException implements Exception {
  const InvalidTrackingEntryException();

  @override
  String toString() => 'Invalid tracking entry.';
}

class TrackingEntry {
  const TrackingEntry._({
    required this.id,
    required this.localDateTime,
    required this.memo,
    required this.createdAt,
  });

  final String id;
  final String localDateTime;
  final String? memo;
  final DateTime createdAt;

  static TrackingEntry create({
    required String id,
    required DateTime localDateTime,
    String? memo,
    required DateTime now,
  }) {
    final formattedLocalDateTime = _storedLocalDateTimeFromLocal(localDateTime);
    final normalizedMemo = _normalizeMemo(memo);
    if (id.isEmpty) {
      throw const InvalidTrackingEntryException();
    }
    return TrackingEntry._(
      id: id,
      localDateTime: formattedLocalDateTime,
      memo: normalizedMemo,
      createdAt: now.toUtc(),
    );
  }

  static TrackingEntry restore({
    required String id,
    required String localDateTime,
    String? memo,
    required DateTime createdAt,
  }) {
    final normalizedMemo = _normalizeMemo(memo);
    if (id.isEmpty || !_isStoredLocalDateTime(localDateTime)) {
      throw const InvalidTrackingEntryException();
    }
    return TrackingEntry._(
      id: id,
      localDateTime: localDateTime,
      memo: normalizedMemo,
      createdAt: createdAt.toUtc(),
    );
  }

  TrackingEntry revise({required DateTime localDateTime, String? memo}) {
    final formattedLocalDateTime = _storedLocalDateTimeFromLocal(localDateTime);
    final normalizedMemo = _normalizeMemo(memo);
    return TrackingEntry._(
      id: id,
      localDateTime: formattedLocalDateTime,
      memo: normalizedMemo,
      createdAt: createdAt,
    );
  }
}

String _storedLocalDateTimeFromLocal(DateTime localDateTime) {
  final local = localDateTime.toLocal();
  final wall = DateTime(
    local.year,
    local.month,
    local.day,
    local.hour,
    local.minute,
    local.second,
  );
  if (wall.year != local.year ||
      wall.month != local.month ||
      wall.day != local.day) {
    throw const InvalidTrackingEntryException();
  }
  final formatted = _formatLocalDateTime(wall);
  if (!_isStoredLocalDateTime(formatted)) {
    throw const InvalidTrackingEntryException();
  }
  return formatted;
}

String? _normalizeMemo(String? memo) {
  if (memo == null) {
    return null;
  }
  final trimmed = memo.trim();
  if (trimmed.isEmpty) {
    return null;
  }
  if (trimmed.contains('\n')) {
    throw const InvalidTrackingEntryException();
  }
  return trimmed;
}

final _storedLocalDateTime = RegExp(
  r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})$',
);

bool _isStoredLocalDateTime(String value) {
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
  return _formatLocalDateTime(parsed) == value;
}

String _formatLocalDateTime(DateTime local) {
  String two(int value) => value.toString().padLeft(2, '0');
  final year = local.year.toString().padLeft(4, '0');
  return '$year-${two(local.month)}-${two(local.day)}'
      'T${two(local.hour)}:${two(local.minute)}:${two(local.second)}';
}
