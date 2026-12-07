import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hypomnema/features/goals/data/goal_repository.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal.dart';

class _FakeUser implements User {
  _FakeUser(this.uid);

  @override
  final String uid;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeFirebaseAuth implements FirebaseAuth {
  _FakeFirebaseAuth({this.currentUser});

  @override
  final User? currentUser;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final firstInstant = DateTime(2026, 12, 7, 23, 30);
  final laterInstant = DateTime(2026, 12, 8, 12, 0);

  test('Given a signed-in user with no journaling goal, when ensure is called, then one document is stored under that user for the clock day', () async {
    // Given
    final firestore = FakeFirebaseFirestore();
    final repository = FirestoreGoalRepository(
      firestore: firestore,
      firebaseAuth: _FakeFirebaseAuth(currentUser: _FakeUser('user-1')),
      clock: () => firstInstant,
    );

    // When
    final goal = await repository.ensureJournalingGoal();

    // Then
    expect(JournalingGoal.id, 'journaling');
    expect(goal.count, 1);
    expect(goal.period, JournalingPeriod.day);
    expect(goal.startDate, '2026-12-07');
    final snapshot = await firestore
        .collection('users')
        .doc('user-1')
        .collection('goals')
        .doc(JournalingGoal.id)
        .get();
    final data = snapshot.data()!;
    expect(snapshot.id, JournalingGoal.id);
    expect(snapshot.reference.path, 'users/user-1/goals/journaling');
    expect(data['count'], 1);
    expect(data['period'], 'day');
    expect(data['startDate'], '2026-12-07');
  });

  test('Given a stored journaling goal, when ensure is called with a later clock, then the stored values are returned and the document is unchanged', () async {
    // Given
    final firestore = FakeFirebaseFirestore();
    final reference = firestore
        .collection('users')
        .doc('user-1')
        .collection('goals')
        .doc(JournalingGoal.id);
    await reference.set({
      'count': 3,
      'period': 'week',
      'startDate': '2026-01-02',
    });
    final before = (await reference.get()).data()!;
    final repository = FirestoreGoalRepository(
      firestore: firestore,
      firebaseAuth: _FakeFirebaseAuth(currentUser: _FakeUser('user-1')),
      clock: () => laterInstant,
    );

    // When
    final goal = await repository.ensureJournalingGoal();

    // Then
    expect(goal.count, 3);
    expect(goal.period, JournalingPeriod.week);
    expect(goal.startDate, '2026-01-02');
    final after = (await reference.get()).data()!;
    expect(after, before);
  });

  test('Given a signed-out user, when ensure is called, then GoalRepositoryException is thrown and nothing is written', () async {
    // Given
    final firestore = FakeFirebaseFirestore();
    final repository = FirestoreGoalRepository(
      firestore: firestore,
      firebaseAuth: _FakeFirebaseAuth(),
      clock: () => firstInstant,
    );

    // When, then
    await expectLater(
      repository.ensureJournalingGoal(),
      throwsA(isA<GoalRepositoryException>()),
    );
    final goals = await firestore.collectionGroup('goals').get();
    expect(goals.docs, isEmpty);
  });

  test('Given a document missing startDate, when ensure is called, then InvalidJournalingGoalException is thrown and the document is left in place', () async {
    // Given
    final firestore = FakeFirebaseFirestore();
    final reference = firestore
        .collection('users')
        .doc('user-1')
        .collection('goals')
        .doc(JournalingGoal.id);
    await reference.set({'count': 1, 'period': 'day'});
    final before = (await reference.get()).data()!;
    final repository = FirestoreGoalRepository(
      firestore: firestore,
      firebaseAuth: _FakeFirebaseAuth(currentUser: _FakeUser('user-1')),
      clock: () => firstInstant,
    );

    // When, then
    await expectLater(
      repository.ensureJournalingGoal(),
      throwsA(isA<InvalidJournalingGoalException>()),
    );
    final after = (await reference.get()).data()!;
    expect(after, before);
  });

  test('Given a goal repository exception, when it is converted to a string, then the string names that failure', () {
    expect(
      const GoalRepositoryException().toString(),
      'Goal requires a signed-in user.',
    );
  });
}
