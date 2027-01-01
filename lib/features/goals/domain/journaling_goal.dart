import 'package:hypomnema/features/goals/domain/calendar_date.dart';

class InvalidJournalingGoalException implements Exception {
  const InvalidJournalingGoalException();

  @override
  String toString() => 'Invalid journaling goal.';
}

enum JournalingPeriod { day, week, month }

JournalingPeriod? tryParseJournalingPeriod(String value) {
  for (final period in JournalingPeriod.values) {
    if (period.name == value) {
      return period;
    }
  }
  return null;
}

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

  static JournalingGoalChange parse({
    required Object? count,
    required Object? period,
    required Object? effectiveDate,
  }) {
    if (count is! int || period is! String || effectiveDate is! String) {
      throw const InvalidJournalingGoalException();
    }
    final parsedPeriod = tryParseJournalingPeriod(period);
    if (count < 1 || parsedPeriod == null || !isCalendarDate(effectiveDate)) {
      throw const InvalidJournalingGoalException();
    }
    return JournalingGoalChange(
      count: count,
      period: parsedPeriod,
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
      startDate: formatCalendarDate(now.toLocal()),
      changes: const [],
    );
  }

  static JournalingGoal parse({
    required int count,
    required String period,
    required String startDate,
    List<Object?>? changes,
  }) {
    final parsedPeriod = tryParseJournalingPeriod(period);
    if (count < 1 || parsedPeriod == null || !isCalendarDate(startDate)) {
      throw const InvalidJournalingGoalException();
    }
    final parsedChanges = _parseChanges(
      changes: changes,
      count: count,
      period: parsedPeriod,
      startDate: startDate,
    );
    return JournalingGoal._(
      count: count,
      period: parsedPeriod,
      startDate: startDate,
      changes: parsedChanges,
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
    final today = formatCalendarDate(now.toLocal());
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

List<JournalingGoalChange> _parseChanges({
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
      JournalingGoalChange.parse(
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
