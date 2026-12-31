import 'package:hypomnema/features/goals/domain/journaling_goal.dart';

class InvalidFrequencyGoalException implements Exception {
  const InvalidFrequencyGoalException();

  @override
  String toString() => 'Invalid frequency goal.';
}

enum FrequencyGoalStatus { upcoming, active }

class FrequencyGoal {
  static const String type = 'frequency';

  const FrequencyGoal._({
    required this.id,
    required this.name,
    required this.description,
    required this.count,
    required this.period,
    required this.startDate,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String? description;
  final int count;
  final JournalingPeriod period;
  final String startDate;
  final DateTime createdAt;

  static FrequencyGoal create({
    required String id,
    required String name,
    String? description,
    required int count,
    required JournalingPeriod period,
    required String startDate,
    required DateTime now,
  }) {
    final trimmedName = name.trim();
    final normalizedDescription = _normalizeDescription(description);
    if (id.isEmpty ||
        id == JournalingGoal.id ||
        trimmedName.isEmpty ||
        count < 1 ||
        !_isCalendarDate(startDate)) {
      throw const InvalidFrequencyGoalException();
    }
    return FrequencyGoal._(
      id: id,
      name: trimmedName,
      description: normalizedDescription,
      count: count,
      period: period,
      startDate: startDate,
      createdAt: now.toUtc(),
    );
  }

  static FrequencyGoal restore({
    required String id,
    required String name,
    String? description,
    required String type,
    required int count,
    required String period,
    required String startDate,
    required DateTime createdAt,
  }) {
    if (type != FrequencyGoal.type) {
      throw const InvalidFrequencyGoalException();
    }
    final trimmedName = name.trim();
    final parsedPeriod = _tryParsePeriod(period);
    final normalizedDescription = _normalizeDescription(description);
    if (id.isEmpty ||
        id == JournalingGoal.id ||
        trimmedName.isEmpty ||
        count < 1 ||
        parsedPeriod == null ||
        !_isCalendarDate(startDate)) {
      throw const InvalidFrequencyGoalException();
    }
    return FrequencyGoal._(
      id: id,
      name: trimmedName,
      description: normalizedDescription,
      count: count,
      period: parsedPeriod,
      startDate: startDate,
      createdAt: createdAt.toUtc(),
    );
  }

  FrequencyGoalStatus statusAt(DateTime now) {
    final today = _formatLocalDate(now.toLocal());
    if (today.compareTo(startDate) < 0) {
      return FrequencyGoalStatus.upcoming;
    }
    return FrequencyGoalStatus.active;
  }
}

String? _normalizeDescription(String? description) {
  if (description == null) {
    return null;
  }
  final trimmed = description.trim();
  if (trimmed.isEmpty) {
    return null;
  }
  if (trimmed.contains('\n')) {
    throw const InvalidFrequencyGoalException();
  }
  return trimmed;
}

JournalingPeriod? _tryParsePeriod(String value) {
  for (final period in JournalingPeriod.values) {
    if (period.name == value) {
      return period;
    }
  }
  return null;
}

final _storedLocalDate = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

bool _isCalendarDate(String value) {
  final match = _storedLocalDate.firstMatch(value);
  if (match == null) {
    return false;
  }
  final parsed = DateTime(
    int.parse(match[1]!),
    int.parse(match[2]!),
    int.parse(match[3]!),
  );
  return _formatLocalDate(parsed) == value;
}

String _formatLocalDate(DateTime local) {
  String two(int value) => value.toString().padLeft(2, '0');
  final year = local.year.toString().padLeft(4, '0');
  return '$year-${two(local.month)}-${two(local.day)}';
}
