class InvalidJournalingGoalException implements Exception {
  const InvalidJournalingGoalException();

  @override
  String toString() => 'Invalid journaling goal.';
}

enum JournalingPeriod { day, week, month }

/// One stored journaling-goal setting and the local day it took effect.
class JournalingGoalChange {
  const JournalingGoalChange({
    required this.count,
    required this.period,
    required this.effectiveDate,
  });

  final int count;
  final JournalingPeriod period;
  final String effectiveDate;

  static JournalingGoalChange restore({
    required Object? count,
    required Object? period,
    required Object? effectiveDate,
  }) {
    if (count is! int || period is! String || effectiveDate is! String) {
      throw const InvalidJournalingGoalException();
    }
    final storedPeriod = _periodFromStored(period);
    if (count < 1 ||
        storedPeriod == null ||
        !_isStoredLocalDate(effectiveDate)) {
      throw const InvalidJournalingGoalException();
    }
    return JournalingGoalChange(
      count: count,
      period: storedPeriod,
      effectiveDate: effectiveDate,
    );
  }
}

class JournalingGoal {
  static const String id = 'journaling';

  const JournalingGoal._({
    required this.count,
    required this.period,
    required this.startDate,
    required this.changes,
  });

  final int count;
  final JournalingPeriod period;
  final String startDate;
  final List<JournalingGoalChange> changes;

  static JournalingGoal create({required DateTime now}) {
    return JournalingGoal._(
      count: 1,
      period: JournalingPeriod.day,
      startDate: _formatLocalDate(now.toLocal()),
      changes: const [],
    );
  }

  static JournalingGoal restore({
    required int count,
    required String period,
    required String startDate,
    List<Object?>? changes,
  }) {
    final storedPeriod = _periodFromStored(period);
    if (count < 1 || storedPeriod == null || !_isStoredLocalDate(startDate)) {
      throw const InvalidJournalingGoalException();
    }
    final storedChanges = _changesFromStored(
      changes: changes,
      count: count,
      period: storedPeriod,
      startDate: startDate,
    );
    return JournalingGoal._(
      count: count,
      period: storedPeriod,
      startDate: startDate,
      changes: storedChanges,
    );
  }

  /// Applies a new count and period for the local day of [now].
  ///
  /// A second save on the same local day replaces that day's change. If the
  /// replacement restores the setting that was in effect before today's change,
  /// today's change is dropped. When that leaves only the original setting,
  /// [changes] is cleared.
  JournalingGoal applyChange({
    required int count,
    required JournalingPeriod period,
    required DateTime now,
  }) {
    if (count < 1) {
      throw const InvalidJournalingGoalException();
    }
    final today = _formatLocalDate(now.toLocal());
    if (count == this.count && period == this.period) {
      return this;
    }

    if (changes.isEmpty) {
      return JournalingGoal._(
        count: count,
        period: period,
        startDate: startDate,
        changes: List.unmodifiable([
          JournalingGoalChange(
            count: this.count,
            period: this.period,
            effectiveDate: startDate,
          ),
          JournalingGoalChange(
            count: count,
            period: period,
            effectiveDate: today,
          ),
        ]),
      );
    }

    final last = changes.last;
    if (last.effectiveDate == today) {
      final previous = changes[changes.length - 2];
      if (count == previous.count && period == previous.period) {
        final remaining = changes.sublist(0, changes.length - 1);
        if (remaining.length == 1) {
          return JournalingGoal._(
            count: remaining.single.count,
            period: remaining.single.period,
            startDate: startDate,
            changes: const [],
          );
        }
        return JournalingGoal._(
          count: remaining.last.count,
          period: remaining.last.period,
          startDate: startDate,
          changes: List.unmodifiable(remaining),
        );
      }
      return JournalingGoal._(
        count: count,
        period: period,
        startDate: startDate,
        changes: List.unmodifiable([
          ...changes.sublist(0, changes.length - 1),
          JournalingGoalChange(
            count: count,
            period: period,
            effectiveDate: today,
          ),
        ]),
      );
    }

    return JournalingGoal._(
      count: count,
      period: period,
      startDate: startDate,
      changes: List.unmodifiable([
        ...changes,
        JournalingGoalChange(
          count: count,
          period: period,
          effectiveDate: today,
        ),
      ]),
    );
  }
}

List<JournalingGoalChange> _changesFromStored({
  required List<Object?>? changes,
  required int count,
  required JournalingPeriod period,
  required String startDate,
}) {
  if (changes == null || changes.isEmpty) {
    return const [];
  }
  final parsed = <JournalingGoalChange>[];
  for (final item in changes) {
    if (item is! Map) {
      throw const InvalidJournalingGoalException();
    }
    parsed.add(
      JournalingGoalChange.restore(
        count: item['count'],
        period: item['period'],
        effectiveDate: item['effectiveDate'],
      ),
    );
  }
  _validateChanges(
    changes: parsed,
    count: count,
    period: period,
    startDate: startDate,
  );
  return List.unmodifiable(parsed);
}

void _validateChanges({
  required List<JournalingGoalChange> changes,
  required int count,
  required JournalingPeriod period,
  required String startDate,
}) {
  if (changes.length < 2) {
    throw const InvalidJournalingGoalException();
  }
  if (changes.first.effectiveDate != startDate) {
    throw const InvalidJournalingGoalException();
  }
  if (changes.last.count != count || changes.last.period != period) {
    throw const InvalidJournalingGoalException();
  }
  for (var i = 0; i < changes.length; i++) {
    final change = changes[i];
    if (change.effectiveDate.compareTo(startDate) < 0) {
      throw const InvalidJournalingGoalException();
    }
    if (i == 0) {
      continue;
    }
    final previous = changes[i - 1];
    final compared = change.effectiveDate.compareTo(previous.effectiveDate);
    if (compared < 0) {
      throw const InvalidJournalingGoalException();
    }
    if (compared == 0 && !(i == 1 && change.effectiveDate == startDate)) {
      throw const InvalidJournalingGoalException();
    }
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
