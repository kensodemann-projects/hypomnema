import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hypomnema/features/goals/domain/tracking_entry.dart';

abstract interface class TrackingEntryRepository {
  Future<TrackingEntry> save({
    required String goalId,
    required DateTime localDateTime,
    String? memo,
  });

  Future<TrackingEntry> read({required String goalId, required String entryId});

  Stream<List<TrackingEntry>> watch({required String goalId});

  Future<TrackingEntry> update({
    required String goalId,
    required TrackingEntry entry,
    required DateTime localDateTime,
    String? memo,
  });

  Future<void> delete({required String goalId, required String entryId});
}

class TrackingEntryRepositoryException implements Exception {
  const TrackingEntryRepositoryException();

  @override
  String toString() => 'Tracking entry requires a signed-in user.';
}

class FirestoreTrackingEntryRepository implements TrackingEntryRepository {
  FirestoreTrackingEntryRepository({
    required this._firestore,
    required this._firebaseAuth,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _firebaseAuth;
  final DateTime Function() _clock;

  @override
  Future<TrackingEntry> save({
    required String goalId,
    required DateTime localDateTime,
    String? memo,
  }) async {
    final uid = _uid();
    final collection = _entries(uid, goalId);
    final entry = TrackingEntry.create(
      id: collection.doc().id,
      localDateTime: localDateTime,
      memo: memo,
      now: _clock(),
    );
    await collection.doc(entry.id).set(_entryToFirestore(entry));
    return entry;
  }

  @override
  Future<TrackingEntry> read({
    required String goalId,
    required String entryId,
  }) async {
    final uid = _uid();
    final snapshot = await _entries(uid, goalId).doc(entryId).get();
    if (!snapshot.exists) {
      throw const InvalidTrackingEntryException();
    }
    return _entryFromSnapshot(entryId, snapshot.data());
  }

  @override
  Stream<List<TrackingEntry>> watch({required String goalId}) {
    final uid = _firebaseAuth.currentUser?.uid;
    if (uid == null) {
      return Stream<List<TrackingEntry>>.error(
        const TrackingEntryRepositoryException(),
      );
    }
    return _entries(uid, goalId)
        .orderBy('localDateTime', descending: true)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => [
            for (final doc in snapshot.docs)
              _entryFromSnapshot(doc.id, doc.data()),
          ],
        );
  }

  @override
  Future<TrackingEntry> update({
    required String goalId,
    required TrackingEntry entry,
    required DateTime localDateTime,
    String? memo,
  }) async {
    final uid = _uid();
    final revised = entry.revise(localDateTime: localDateTime, memo: memo);
    final data = <String, Object?>{'localDateTime': revised.localDateTime};
    if (revised.memo == null) {
      data['memo'] = FieldValue.delete();
    } else {
      data['memo'] = revised.memo;
    }
    try {
      await _entries(uid, goalId).doc(entry.id).update(data);
    } on FirebaseException catch (error) {
      if (error.code == 'not-found') {
        throw const InvalidTrackingEntryException();
      }
      rethrow;
    }
    return revised;
  }

  @override
  Future<void> delete({required String goalId, required String entryId}) async {
    final uid = _uid();
    await _entries(uid, goalId).doc(entryId).delete();
  }

  TrackingEntry _entryFromSnapshot(String id, Map<String, dynamic>? data) {
    final localDateTime = data?['localDateTime'];
    final memo = data?['memo'];
    final createdAt = data?['createdAt'];
    if (localDateTime is! String || createdAt is! Timestamp) {
      throw const InvalidTrackingEntryException();
    }
    if (memo != null && memo is! String) {
      throw const InvalidTrackingEntryException();
    }
    return TrackingEntry.restore(
      id: id,
      localDateTime: localDateTime,
      memo: memo as String?,
      createdAt: createdAt.toDate(),
    );
  }

  Map<String, Object?> _entryToFirestore(TrackingEntry entry) {
    final data = <String, Object?>{
      'localDateTime': entry.localDateTime,
      'createdAt': Timestamp.fromDate(entry.createdAt),
    };
    if (entry.memo != null) {
      data['memo'] = entry.memo;
    }
    return data;
  }

  String _uid() {
    final uid = _firebaseAuth.currentUser?.uid;
    if (uid == null) {
      throw const TrackingEntryRepositoryException();
    }
    return uid;
  }

  CollectionReference<Map<String, dynamic>> _entries(
    String uid,
    String goalId,
  ) {
    return _firestore
        .collection('users')
        .doc(uid)
        .collection('goals')
        .doc(goalId)
        .collection('entries');
  }
}
