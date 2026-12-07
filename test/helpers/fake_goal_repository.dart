import 'package:hypomnema/features/goals/data/goal_repository.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal.dart';

class FakeGoalRepository implements GoalRepository {
  var ensureCalls = 0;

  @override
  Future<JournalingGoal> ensureJournalingGoal() async {
    ensureCalls += 1;
    return JournalingGoal.create(now: DateTime(2026, 12, 7));
  }
}
