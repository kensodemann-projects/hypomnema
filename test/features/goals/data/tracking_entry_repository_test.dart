import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hypomnema/features/goals/data/tracking_entry_repository.dart';
import 'package:hypomnema/features/goals/domain/tracking_entry.dart';

import '../../../helpers/fake_firebase.dart';

void main() {
  const goalId = 'goal-1';
  final yesterdayLocal = DateTime(2026, 12, 7, 21, 15);
  final clock = DateTime(2026, 12, 8, 9);

  test('Given entered local time yesterday, when save is called, then localDateTime and clock createdAt are stored', () async {
    final firestore = FakeFirebaseFirestore();
    final repository = FirestoreTrackingEntryRepository(
      firestore: firestore,
      firebaseAuth: FakeFirebaseAuth(currentUser: FakeFirebaseUser('user-1')),
      clock: () => clock,
    );

    final entry = await repository.save(
      goalId: goalId,
      localDateTime: yesterdayLocal,
      memo: 'felt good',
    );

    final snapshot = await firestore
        .collection('users')
        .doc('user-1')
        .collection('goals')
        .doc(goalId)
        .collection('entries')
        .doc(entry.id)
        .get();
    final data = snapshot.data()!;
    expect(
      snapshot.reference.path,
      'users/user-1/goals/$goalId/entries/${entry.id}',
    );
    expect(data['localDateTime'], '2026-12-07T21:15:00');
    expect(data['createdAt'], Timestamp.fromDate(clock.toUtc()));
    expect(data['memo'], 'felt good');
    expect(entry.createdAt, clock.toUtc());
  });

  test('Given two saved entries, when watch is listened to, then they emit newest first by localDateTime', () async {
    final firestore = FakeFirebaseFirestore();
    final repository = FirestoreTrackingEntryRepository(
      firestore: firestore,
      firebaseAuth: FakeFirebaseAuth(currentUser: FakeFirebaseUser('user-1')),
      clock: () => clock,
    );
    final older = await repository.save(
      goalId: goalId,
      localDateTime: DateTime(2026, 12, 6, 10),
    );
    final newer = await repository.save(
      goalId: goalId,
      localDateTime: DateTime(2026, 12, 7, 10),
    );
    final watch = StreamIterator(repository.watch(goalId: goalId));

    final hasSnapshot = await watch.moveNext();
    final entries = watch.current;
    await watch.cancel();

    expect(hasSnapshot, isTrue);
    expect(entries.map((entry) => entry.id), [newer.id, older.id]);
    expect(entries.first.localDateTime, '2026-12-07T10:00:00');
    expect(entries.last.localDateTime, '2026-12-06T10:00:00');
  });

  test('Given two entries with the same localDateTime, when watch is listened to, then they emit newest createdAt first', () async {
    final instants = [DateTime(2026, 12, 7, 10), DateTime(2026, 12, 8, 10)];
    var clockCalls = 0;
    final firestore = FakeFirebaseFirestore();
    final repository = FirestoreTrackingEntryRepository(
      firestore: firestore,
      firebaseAuth: FakeFirebaseAuth(currentUser: FakeFirebaseUser('user-1')),
      clock: () {
        final instant = instants[clockCalls];
        clockCalls += 1;
        return instant;
      },
    );
    final sharedLocal = DateTime(2026, 12, 6, 10);
    final earlierCreated = await repository.save(
      goalId: goalId,
      localDateTime: sharedLocal,
    );
    final laterCreated = await repository.save(
      goalId: goalId,
      localDateTime: sharedLocal,
    );
    final watch = StreamIterator(repository.watch(goalId: goalId));

    final hasSnapshot = await watch.moveNext();
    final entries = watch.current;
    await watch.cancel();

    expect(hasSnapshot, isTrue);
    expect(entries.map((entry) => entry.id), [
      laterCreated.id,
      earlierCreated.id,
    ]);
    expect(entries.first.createdAt.isAfter(entries.last.createdAt), isTrue);
  });

  test('Given a saved entry, when update is called, then localDateTime and memo change and createdAt stays', () async {
    final firestore = FakeFirebaseFirestore();
    final repository = FirestoreTrackingEntryRepository(
      firestore: firestore,
      firebaseAuth: FakeFirebaseAuth(currentUser: FakeFirebaseUser('user-1')),
      clock: () => clock,
    );
    final entry = await repository.save(
      goalId: goalId,
      localDateTime: yesterdayLocal,
      memo: 'first',
    );

    final revised = await repository.update(
      goalId: goalId,
      entry: entry,
      localDateTime: DateTime(2026, 12, 6, 18, 30),
      memo: 'updated',
    );

    expect(revised.localDateTime, '2026-12-06T18:30:00');
    expect(revised.memo, 'updated');
    expect(revised.createdAt, entry.createdAt);
    final data =
        (await firestore
                .collection('users')
                .doc('user-1')
                .collection('goals')
                .doc(goalId)
                .collection('entries')
                .doc(entry.id)
                .get())
            .data()!;
    expect(data['localDateTime'], '2026-12-06T18:30:00');
    expect(data['memo'], 'updated');
    expect(data['createdAt'], Timestamp.fromDate(entry.createdAt));
  });

  test(
    'Given a saved entry, when delete is called, then the document is removed',
    () async {
      final firestore = FakeFirebaseFirestore();
      final repository = FirestoreTrackingEntryRepository(
        firestore: firestore,
        firebaseAuth: FakeFirebaseAuth(currentUser: FakeFirebaseUser('user-1')),
        clock: () => clock,
      );
      final entry = await repository.save(
        goalId: goalId,
        localDateTime: yesterdayLocal,
      );

      await repository.delete(goalId: goalId, entryId: entry.id);

      expect(
        (await firestore
                .collection('users')
                .doc('user-1')
                .collection('goals')
                .doc(goalId)
                .collection('entries')
                .doc(entry.id)
                .get())
            .exists,
        isFalse,
      );
    },
  );

  test('Given a missing entry, when update is called, then InvalidTrackingEntryException is thrown', () async {
    final repository = FirestoreTrackingEntryRepository(
      firestore: FakeFirebaseFirestore(),
      firebaseAuth: FakeFirebaseAuth(currentUser: FakeFirebaseUser('user-1')),
      clock: () => clock,
    );
    final saved = await repository.save(
      goalId: goalId,
      localDateTime: yesterdayLocal,
    );
    await repository.delete(goalId: goalId, entryId: saved.id);

    await expectLater(
      repository.update(
        goalId: goalId,
        entry: saved,
        localDateTime: DateTime(2026, 12, 6, 18, 30),
      ),
      throwsA(isA<InvalidTrackingEntryException>()),
    );
  });

  test('Given a saved entry, when read is called, then the stored entry is returned', () async {
    final repository = FirestoreTrackingEntryRepository(
      firestore: FakeFirebaseFirestore(),
      firebaseAuth: FakeFirebaseAuth(currentUser: FakeFirebaseUser('user-1')),
      clock: () => clock,
    );
    final saved = await repository.save(
      goalId: goalId,
      localDateTime: yesterdayLocal,
      memo: 'note',
    );

    final read = await repository.read(goalId: goalId, entryId: saved.id);

    expect(read.id, saved.id);
    expect(read.localDateTime, saved.localDateTime);
    expect(read.memo, saved.memo);
    expect(read.createdAt, saved.createdAt);
  });

  test('Given a signed-out user, when watch is listened to, then TrackingEntryRepositoryException is emitted', () async {
    final repository = FirestoreTrackingEntryRepository(
      firestore: FakeFirebaseFirestore(),
      firebaseAuth: FakeFirebaseAuth(),
      clock: () => clock,
    );
    final watch = StreamIterator(repository.watch(goalId: goalId));

    await expectLater(
      watch.moveNext(),
      throwsA(isA<TrackingEntryRepositoryException>()),
    );
    await watch.cancel();
  });

  test('Given a signed-out user, when save is called, then TrackingEntryRepositoryException is thrown and nothing is written', () async {
    final firestore = FakeFirebaseFirestore();
    final repository = FirestoreTrackingEntryRepository(
      firestore: firestore,
      firebaseAuth: FakeFirebaseAuth(),
      clock: () => clock,
    );

    await expectLater(
      repository.save(goalId: goalId, localDateTime: yesterdayLocal),
      throwsA(isA<TrackingEntryRepositoryException>()),
    );
    final entries = await firestore.collectionGroup('entries').get();
    expect(entries.docs, isEmpty);
  });

  test('Given an invalid stored entry, when read is called, then InvalidTrackingEntryException is thrown and the document is left in place', () async {
    final firestore = FakeFirebaseFirestore();
    const entryId = 'entry-bad';
    await firestore
        .collection('users')
        .doc('user-1')
        .collection('goals')
        .doc(goalId)
        .collection('entries')
        .doc(entryId)
        .set({
          'localDateTime': 'not-a-datetime',
          'createdAt': Timestamp.fromDate(clock),
        });
    final before =
        (await firestore
                .collection('users')
                .doc('user-1')
                .collection('goals')
                .doc(goalId)
                .collection('entries')
                .doc(entryId)
                .get())
            .data()!;
    final repository = FirestoreTrackingEntryRepository(
      firestore: firestore,
      firebaseAuth: FakeFirebaseAuth(currentUser: FakeFirebaseUser('user-1')),
      clock: () => clock,
    );

    await expectLater(
      repository.read(goalId: goalId, entryId: entryId),
      throwsA(isA<InvalidTrackingEntryException>()),
    );
    final after =
        (await firestore
                .collection('users')
                .doc('user-1')
                .collection('goals')
                .doc(goalId)
                .collection('entries')
                .doc(entryId)
                .get())
            .data()!;
    expect(after, before);
  });

  test('Given a tracking entry repository exception, when it is converted to a string, then the string names that failure', () {
    expect(
      const TrackingEntryRepositoryException().toString(),
      'Tracking entry requires a signed-in user.',
    );
  });
}
