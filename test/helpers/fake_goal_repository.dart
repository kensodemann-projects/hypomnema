import 'package:hypomnema/features/goals/data/goal_repository.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal.dart';

class FakeGoalRepository implements GoalRepository {
  FakeGoalRepository({DateTime Function()? clock})
    : _clock = clock ?? (() => DateTime(2026, 12, 7));

  final DateTime Function() _clock;
  var ensureCalls = 0;
  var saveCalls = 0;
  var saveShouldFail = false;
  JournalingGoal? savedGoal;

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
}
