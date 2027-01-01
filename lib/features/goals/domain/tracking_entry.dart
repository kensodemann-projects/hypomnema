import 'package:hypomnema/features/goals/domain/calendar_date.dart';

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
    if (id.isEmpty || !isStoredLocalDateTime(localDateTime)) {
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
  final formatted = formatStoredLocalDateTime(localDateTime.toLocal());
  if (!isStoredLocalDateTime(formatted)) {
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
