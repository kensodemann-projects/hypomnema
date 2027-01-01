import 'package:hypomnema/features/goals/domain/calendar_date.dart';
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
        !isCalendarDate(startDate)) {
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
    final parsedPeriod = tryParseJournalingPeriod(period);
    final normalizedDescription = _normalizeDescription(description);
    if (id.isEmpty ||
        id == JournalingGoal.id ||
        trimmedName.isEmpty ||
        count < 1 ||
        parsedPeriod == null ||
        !isCalendarDate(startDate)) {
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
    final today = formatCalendarDate(now.toLocal());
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
  return trimmed;
}
