import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hypomnema/features/goals/domain/frequency_goal.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal.dart';

abstract interface class GoalRepository {
  Future<JournalingGoal> ensureJournalingGoal();

  Future<JournalingGoal> saveJournalingGoalChange({
    required int count,
    required JournalingPeriod period,
  });

  Future<FrequencyGoal> createFrequencyGoal({
    required String name,
    String? description,
    required int count,
    required JournalingPeriod period,
    required String startDate,
  });

  Future<FrequencyGoal> readFrequencyGoal(String id);

  Stream<List<FrequencyGoal>> watchFrequencyGoals();

  Future<FrequencyGoal> updateFrequencyGoal({
    required String id,
    required String name,
    String? description,
    required int count,
    required JournalingPeriod period,
    required String startDate,
  });

  Future<void> deleteFrequencyGoal(String id);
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

  @override
  Future<FrequencyGoal> createFrequencyGoal({
    required String name,
    String? description,
    required int count,
    required JournalingPeriod period,
    required String startDate,
  }) async {
    final uid = _uid();
    final reference = _goalsCollection(uid).doc();
    final goal = FrequencyGoal.create(
      id: reference.id,
      name: name,
      description: description,
      count: count,
      period: period,
      startDate: startDate,
      now: _clock(),
    );
    await reference.set(_frequencyToFirestore(goal));
    return goal;
  }

  @override
  Future<FrequencyGoal> readFrequencyGoal(String id) async {
    final uid = _uid();
    if (id == JournalingGoal.id) {
      throw const InvalidFrequencyGoalException();
    }
    final snapshot = await _goalsCollection(uid).doc(id).get();
    if (!snapshot.exists) {
      throw const InvalidFrequencyGoalException();
    }
    return _frequencyFromSnapshot(id, snapshot.data());
  }

  @override
  Stream<List<FrequencyGoal>> watchFrequencyGoals() {
    final uid = _firebaseAuth.currentUser?.uid;
    if (uid == null) {
      return Stream<List<FrequencyGoal>>.error(const GoalRepositoryException());
    }
    return _goalsCollection(uid)
        .orderBy('createdAt')
        .snapshots()
        .map(_frequencyGoalsFromSnapshot);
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
    final uid = _uid();
    if (id == JournalingGoal.id) {
      throw const InvalidFrequencyGoalException();
    }
    final reference = _goalsCollection(uid).doc(id);
    final snapshot = await reference.get();
    if (!snapshot.exists) {
      throw const InvalidFrequencyGoalException();
    }
    final existing = _frequencyFromSnapshot(id, snapshot.data());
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
    final data = <String, Object?>{
      'name': updated.name,
      'type': FrequencyGoal.type,
      'count': updated.count,
      'period': updated.period.name,
      'startDate': updated.startDate,
    };
    if (updated.description == null) {
      data['description'] = FieldValue.delete();
    } else {
      data['description'] = updated.description;
    }
    await reference.update(data);
    return updated;
  }

  @override
  Future<void> deleteFrequencyGoal(String id) async {
    final uid = _uid();
    if (id == JournalingGoal.id) {
      throw const InvalidFrequencyGoalException();
    }
    final reference = _goalsCollection(uid).doc(id);
    final entries = await reference
        .collection('entries')
        .get(const GetOptions(source: Source.server));
    final batch = _firestore.batch();
    for (final entry in entries.docs) {
      batch.delete(entry.reference);
    }
    batch.delete(reference);
    await batch.commit();
  }

  List<FrequencyGoal> _frequencyGoalsFromSnapshot(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    final goals = <FrequencyGoal>[];
    for (final doc in snapshot.docs) {
      if (doc.id == JournalingGoal.id) {
        continue;
      }
      final type = doc.data()['type'];
      if (type != FrequencyGoal.type) {
        continue;
      }
      goals.add(_frequencyFromSnapshot(doc.id, doc.data()));
    }
    return goals;
  }

  FrequencyGoal _frequencyFromSnapshot(String id, Map<String, dynamic>? data) {
    final name = data?['name'];
    final description = data?['description'];
    final type = data?['type'];
    final count = data?['count'];
    final period = data?['period'];
    final startDate = data?['startDate'];
    final createdAt = data?['createdAt'];
    if (name is! String ||
        type is! String ||
        count is! int ||
        period is! String ||
        startDate is! String ||
        createdAt is! Timestamp) {
      throw const InvalidFrequencyGoalException();
    }
    if (description != null && description is! String) {
      throw const InvalidFrequencyGoalException();
    }
    if (type != FrequencyGoal.type) {
      throw const InvalidFrequencyGoalException();
    }
    return FrequencyGoal.restore(
      id: id,
      name: name,
      description: description as String?,
      type: type,
      count: count,
      period: period,
      startDate: startDate,
      createdAt: createdAt.toDate(),
    );
  }

  Map<String, Object?> _frequencyToFirestore(FrequencyGoal goal) {
    final data = <String, Object?>{
      'name': goal.name,
      'type': FrequencyGoal.type,
      'count': goal.count,
      'period': goal.period.name,
      'startDate': goal.startDate,
      'createdAt': Timestamp.fromDate(goal.createdAt),
    };
    if (goal.description != null) {
      data['description'] = goal.description;
    }
    return data;
  }

  CollectionReference<Map<String, dynamic>> _goalsCollection(String uid) {
    return _firestore.collection('users').doc(uid).collection('goals');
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
    return JournalingGoal.parse(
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
