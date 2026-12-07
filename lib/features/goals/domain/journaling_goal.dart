class InvalidJournalingGoalException implements Exception {
  const InvalidJournalingGoalException();

  @override
  String toString() => 'Invalid journaling goal.';
}

enum JournalingPeriod { day, week, month }

class JournalingGoal {
  static const String id = 'journaling';

  const JournalingGoal._({
    required this.count,
    required this.period,
    required this.startDate,
  });

  final int count;
  final JournalingPeriod period;
  final String startDate;

  static JournalingGoal create({required DateTime now}) {
    return JournalingGoal._(
      count: 1,
      period: JournalingPeriod.day,
      startDate: _formatLocalDate(now.toLocal()),
    );
  }

  static JournalingGoal restore({
    required int count,
    required String period,
    required String startDate,
  }) {
    final storedPeriod = _periodFromStored(period);
    if (count < 1 || storedPeriod == null || !_isStoredLocalDate(startDate)) {
      throw const InvalidJournalingGoalException();
    }
    return JournalingGoal._(
      count: count,
      period: storedPeriod,
      startDate: startDate,
    );
  }
}

JournalingPeriod? _periodFromStored(String value) {
  for (final period in JournalingPeriod.values) {
    if (period.name == value) {
      return period;
    }
  }
  return null;
}

final _storedLocalDate = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

bool _isStoredLocalDate(String value) {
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
