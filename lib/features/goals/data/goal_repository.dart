import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal.dart';

abstract interface class GoalRepository {
  Future<JournalingGoal> ensureJournalingGoal();
}

class GoalRepositoryException implements Exception {
  const GoalRepositoryException();

  @override
  String toString() => 'Goal requires a signed-in user.';
}

class FirestoreGoalRepository implements GoalRepository {
  FirestoreGoalRepository({
    required this._firestore,
    required this._firebaseAuth,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _firebaseAuth;
  final DateTime Function() _clock;

  @override
  Future<JournalingGoal> ensureJournalingGoal() async {
    final uid = _uid();
    final reference = _firestore
        .collection('users')
        .doc(uid)
        .collection('goals')
        .doc(JournalingGoal.id);

    return _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);
      if (!snapshot.exists) {
        final goal = JournalingGoal.create(now: _clock());
        transaction.set(reference, {
          'count': goal.count,
          'period': goal.period.name,
          'startDate': goal.startDate,
        });
        return goal;
      }

      final data = snapshot.data();
      final count = data?['count'];
      final period = data?['period'];
      final startDate = data?['startDate'];
      if (count is! int || period is! String || startDate is! String) {
        throw const InvalidJournalingGoalException();
      }
      return JournalingGoal.restore(
        count: count,
        period: period,
        startDate: startDate,
      );
    });
  }

  String _uid() {
    final uid = _firebaseAuth.currentUser?.uid;
    if (uid == null) {
      throw const GoalRepositoryException();
    }
    return uid;
  }
}
