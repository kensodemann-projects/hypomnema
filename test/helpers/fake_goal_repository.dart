import 'dart:async';

import 'package:hypomnema/features/goals/data/goal_repository.dart';
import 'package:hypomnema/features/goals/domain/frequency_goal.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal.dart';

class FakeGoalRepository implements GoalRepository {
  FakeGoalRepository({DateTime Function()? clock})
    : _clock = clock ?? (() => DateTime(2026, 12, 7));

  final DateTime Function() _clock;
  var ensureCalls = 0;
  var saveCalls = 0;
  var saveShouldFail = false;
  JournalingGoal? savedGoal;

  final _frequencyGoals = <FrequencyGoal>[];
  final _frequencyUpdates = StreamController<List<FrequencyGoal>>.broadcast();
  var _nextFrequencyId = 0;

  @override
  Future<JournalingGoal> ensureJournalingGoal() async {
    ensureCalls += 1;
    return savedGoal ?? JournalingGoal.create(now: _clock());
  }

  @override
  Future<JournalingGoal> saveJournalingGoalChange({
    required int count,
    required JournalingPeriod period,
  }) async {
    saveCalls += 1;
    if (saveShouldFail) {
      throw Exception('save failed');
    }
    if (count < 1) {
      throw const InvalidJournalingGoalException();
    }
    final current = savedGoal ?? JournalingGoal.create(now: _clock());
    savedGoal = current.applyChange(
      count: count,
      period: period,
      now: _clock(),
    );
    return savedGoal!;
  }

  @override
  Future<FrequencyGoal> createFrequencyGoal({
    required String name,
    String? description,
    required int count,
    required JournalingPeriod period,
    required String startDate,
  }) async {
    _nextFrequencyId += 1;
    final goal = FrequencyGoal.create(
      id: 'frequency-$_nextFrequencyId',
      name: name,
      description: description,
      count: count,
      period: period,
      startDate: startDate,
      now: _clock(),
    );
    _frequencyGoals.add(goal);
    _publishFrequencyGoals();
    return goal;
  }

  @override
  Future<FrequencyGoal> readFrequencyGoal(String id) async {
    for (final goal in _frequencyGoals) {
      if (goal.id == id) {
        return goal;
      }
    }
    throw const InvalidFrequencyGoalException();
  }

  @override
  Stream<List<FrequencyGoal>> watchFrequencyGoals() async* {
    yield List<FrequencyGoal>.unmodifiable(_frequencyGoals);
    yield* _frequencyUpdates.stream;
  }

  @override
  Future<FrequencyGoal> updateFrequencyGoal({
    required String id,
    required String name,
    String? description,
    required int count,
    required JournalingPeriod period,
    required String startDate,
  }) async {
    final index = _frequencyGoals.indexWhere((goal) => goal.id == id);
    if (index < 0) {
      throw const InvalidFrequencyGoalException();
    }
    final existing = _frequencyGoals[index];
    final updated = FrequencyGoal.restore(
      id: existing.id,
      name: name,
      description: description,
      type: FrequencyGoal.type,
      count: count,
      period: period.name,
      startDate: startDate,
      createdAt: existing.createdAt,
    );
    _frequencyGoals[index] = updated;
    _publishFrequencyGoals();
    return updated;
  }

  @override
  Future<void> deleteFrequencyGoal(String id) async {
    if (id == JournalingGoal.id) {
      throw const InvalidFrequencyGoalException();
    }
    _frequencyGoals.removeWhere((goal) => goal.id == id);
    _publishFrequencyGoals();
  }

  void _publishFrequencyGoals() {
    if (_frequencyUpdates.hasListener) {
      _frequencyUpdates.add(List<FrequencyGoal>.unmodifiable(_frequencyGoals));
    }
  }
}
