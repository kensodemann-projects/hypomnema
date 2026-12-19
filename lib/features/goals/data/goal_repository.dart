import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal.dart';

abstract interface class GoalRepository {
  Future<JournalingGoal> ensureJournalingGoal();

  Future<JournalingGoal> saveJournalingGoalChange({
    required int count,
    required JournalingPeriod period,
  });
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

      return _goalFromSnapshot(snapshot.data());
    });
  }

  @override
  Future<JournalingGoal> saveJournalingGoalChange({
    required int count,
    required JournalingPeriod period,
  }) async {
    if (count < 1) {
      throw const InvalidJournalingGoalException();
    }
    final uid = _uid();
    final reference = _firestore
        .collection('users')
        .doc(uid)
        .collection('goals')
        .doc(JournalingGoal.id);

    return _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);
      if (!snapshot.exists) {
        throw const InvalidJournalingGoalException();
      }
      final current = _goalFromSnapshot(snapshot.data());
      final updated = current.applyChange(
        count: count,
        period: period,
        now: _clock(),
      );
      final data = <String, Object?>{
        'count': updated.count,
        'period': updated.period.name,
        'startDate': updated.startDate,
      };
      if (updated.changes.isEmpty) {
        data['changes'] = FieldValue.delete();
      } else {
        data['changes'] = [
          for (final change in updated.changes)
            {
              'count': change.count,
              'period': change.period.name,
              'effectiveDate': change.effectiveDate,
            },
        ];
      }
      transaction.update(reference, data);
      return updated;
    });
  }

  JournalingGoal _goalFromSnapshot(Map<String, dynamic>? data) {
    final count = data?['count'];
    final period = data?['period'];
    final startDate = data?['startDate'];
    final changes = data?['changes'];
    if (count is! int || period is! String || startDate is! String) {
      throw const InvalidJournalingGoalException();
    }
    if (changes != null && changes is! List) {
      throw const InvalidJournalingGoalException();
    }
    return JournalingGoal.restore(
      count: count,
      period: period,
      startDate: startDate,
      changes: changes == null ? null : List<Object?>.from(changes as List),
    );
  }

  String _uid() {
    final uid = _firebaseAuth.currentUser?.uid;
    if (uid == null) {
      throw const GoalRepositoryException();
    }
    return uid;
  }
}
