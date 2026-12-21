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

  test('Given a stored goal without changes, when ensure is called, then the current setting restores from the start date', () async {
    // Given
    final firestore = FakeFirebaseFirestore();
    await firestore
        .collection('users')
        .doc('user-1')
        .collection('goals')
        .doc(JournalingGoal.id)
        .set({'count': 1, 'period': 'day', 'startDate': '2026-11-01'});
    final repository = FirestoreGoalRepository(
      firestore: firestore,
      firebaseAuth: _FakeFirebaseAuth(currentUser: _FakeUser('user-1')),
      clock: () => laterInstant,
    );

    // When
    final goal = await repository.ensureJournalingGoal();

    // Then
    expect(goal.count, 1);
    expect(goal.period, JournalingPeriod.day);
    expect(goal.startDate, '2026-11-01');
    expect(goal.changes, isEmpty);
  });

  test('Given the default stored goal, when the first change is saved, then the previous setting and the new setting are stored', () async {
    // Given
    final firestore = FakeFirebaseFirestore();
    final reference = firestore
        .collection('users')
        .doc('user-1')
        .collection('goals')
        .doc(JournalingGoal.id);
    await reference.set({
      'count': 1,
      'period': 'day',
      'startDate': '2026-11-01',
    });
    final repository = FirestoreGoalRepository(
      firestore: firestore,
      firebaseAuth: _FakeFirebaseAuth(currentUser: _FakeUser('user-1')),
      clock: () => DateTime(2026, 11, 15, 9),
    );

    // When
    final saved = await repository.saveJournalingGoalChange(
      count: 20,
      period: JournalingPeriod.month,
    );

    // Then
    expect(saved.count, 20);
    expect(saved.period, JournalingPeriod.month);
    expect(saved.startDate, '2026-11-01');
    expect(saved.changes, hasLength(2));
    final data = (await reference.get()).data()!;
    expect(data['count'], 20);
    expect(data['period'], 'month');
    expect(data['startDate'], '2026-11-01');
    expect(data['changes'], [
      {'count': 1, 'period': 'day', 'effectiveDate': '2026-11-01'},
      {'count': 20, 'period': 'month', 'effectiveDate': '2026-11-15'},
    ]);
  });

  test('Given a goal that already changed, when a later day is saved, then the new setting is appended', () async {
    // Given
    final firestore = FakeFirebaseFirestore();
    final reference = firestore
        .collection('users')
        .doc('user-1')
        .collection('goals')
        .doc(JournalingGoal.id);
    await reference.set({
      'count': 20,
      'period': 'month',
      'startDate': '2026-11-01',
      'changes': [
        {'count': 1, 'period': 'day', 'effectiveDate': '2026-11-01'},
        {'count': 20, 'period': 'month', 'effectiveDate': '2026-11-15'},
      ],
    });
    final repository = FirestoreGoalRepository(
      firestore: firestore,
      firebaseAuth: _FakeFirebaseAuth(currentUser: _FakeUser('user-1')),
      clock: () => DateTime(2026, 11, 20, 18),
    );

    // When
    final saved = await repository.saveJournalingGoalChange(
      count: 1,
      period: JournalingPeriod.day,
    );

    // Then
    expect(saved.changes, hasLength(3));
    expect(saved.changes.last.effectiveDate, '2026-11-20');
    final data = (await reference.get()).data()!;
    expect(data['count'], 1);
    expect(data['period'], 'day');
    expect((data['changes'] as List), hasLength(3));
  });

  test('Given a change already saved today, when another setting is saved the same day, then that day keeps one change', () async {
    // Given
    final firestore = FakeFirebaseFirestore();
    final reference = firestore
        .collection('users')
        .doc('user-1')
        .collection('goals')
        .doc(JournalingGoal.id);
    await reference.set({
      'count': 20,
      'period': 'month',
      'startDate': '2026-11-01',
      'changes': [
        {'count': 1, 'period': 'day', 'effectiveDate': '2026-11-01'},
        {'count': 20, 'period': 'month', 'effectiveDate': '2026-11-15'},
      ],
    });
    final repository = FirestoreGoalRepository(
      firestore: firestore,
      firebaseAuth: _FakeFirebaseAuth(currentUser: _FakeUser('user-1')),
      clock: () => DateTime(2026, 11, 15, 21),
    );

    // When
    final saved = await repository.saveJournalingGoalChange(
      count: 3,
      period: JournalingPeriod.week,
    );

    // Then
    expect(saved.count, 3);
    expect(saved.period, JournalingPeriod.week);
    expect(saved.changes, hasLength(2));
    expect(saved.changes.last.effectiveDate, '2026-11-15');
    final data = (await reference.get()).data()!;
    expect(data['changes'], [
      {'count': 1, 'period': 'day', 'effectiveDate': '2026-11-01'},
      {'count': 3, 'period': 'week', 'effectiveDate': '2026-11-15'},
    ]);
  });

  test('Given a change already saved today, when the previous setting is saved the same day, then changes is deleted and ensure restores an empty list', () async {
    // Given
    final firestore = FakeFirebaseFirestore();
    final reference = firestore
        .collection('users')
        .doc('user-1')
        .collection('goals')
        .doc(JournalingGoal.id);
    await reference.set({
      'count': 1,
      'period': 'day',
      'startDate': '2026-11-01',
    });
    final repository = FirestoreGoalRepository(
      firestore: firestore,
      firebaseAuth: _FakeFirebaseAuth(currentUser: _FakeUser('user-1')),
      clock: () => DateTime(2026, 11, 15, 9),
    );
    await repository.saveJournalingGoalChange(
      count: 20,
      period: JournalingPeriod.month,
    );

    // When
    final saved = await repository.saveJournalingGoalChange(
      count: 1,
      period: JournalingPeriod.day,
    );
    final restored = await repository.ensureJournalingGoal();

    // Then
    expect(saved.count, 1);
    expect(saved.period, JournalingPeriod.day);
    expect(saved.startDate, '2026-11-01');
    expect(saved.changes, isEmpty);
    final data = (await reference.get()).data()!;
    expect(data.containsKey('changes'), isFalse);
    expect(data['count'], 1);
    expect(data['period'], 'day');
    expect(data['startDate'], '2026-11-01');
    expect(restored.count, 1);
    expect(restored.period, JournalingPeriod.day);
    expect(restored.startDate, '2026-11-01');
    expect(restored.changes, isEmpty);
  });

  test('Given a signed-out user, when a change is saved, then GoalRepositoryException is thrown and nothing is written', () async {
    // Given
    final firestore = FakeFirebaseFirestore();
    final repository = FirestoreGoalRepository(
      firestore: firestore,
      firebaseAuth: _FakeFirebaseAuth(),
      clock: () => firstInstant,
    );

    // When, then
    await expectLater(
      repository.saveJournalingGoalChange(
        count: 20,
        period: JournalingPeriod.month,
      ),
      throwsA(isA<GoalRepositoryException>()),
    );
    final goals = await firestore.collectionGroup('goals').get();
    expect(goals.docs, isEmpty);
  });

  test('Given invalid stored changes, when ensure is called, then InvalidJournalingGoalException is thrown and the document is left in place', () async {
    // Given
    final firestore = FakeFirebaseFirestore();
    final reference = firestore
        .collection('users')
        .doc('user-1')
        .collection('goals')
        .doc(JournalingGoal.id);
    await reference.set({
      'count': 20,
      'period': 'month',
      'startDate': '2026-11-01',
      'changes': [
        {'count': 0, 'period': 'day', 'effectiveDate': '2026-11-01'},
        {'count': 20, 'period': 'month', 'effectiveDate': '2026-11-15'},
      ],
    });
    final before = (await reference.get()).data()!;
    final repository = FirestoreGoalRepository(
      firestore: firestore,
      firebaseAuth: _FakeFirebaseAuth(currentUser: _FakeUser('user-1')),
      clock: () => laterInstant,
    );

    // When, then
    await expectLater(
      repository.ensureJournalingGoal(),
      throwsA(isA<InvalidJournalingGoalException>()),
    );
    final after = (await reference.get()).data()!;
    expect(after, before);
  });

  test('Given a count below 1, when a change is saved, then InvalidJournalingGoalException is thrown and the document is unchanged', () async {
    // Given
    final firestore = FakeFirebaseFirestore();
    final reference = firestore
        .collection('users')
        .doc('user-1')
        .collection('goals')
        .doc(JournalingGoal.id);
    await reference.set({
      'count': 1,
      'period': 'day',
      'startDate': '2026-11-01',
    });
    final before = (await reference.get()).data()!;
    final repository = FirestoreGoalRepository(
      firestore: firestore,
      firebaseAuth: _FakeFirebaseAuth(currentUser: _FakeUser('user-1')),
      clock: () => DateTime(2026, 11, 15, 9),
    );

    // When, then
    await expectLater(
      repository.saveJournalingGoalChange(
        count: 0,
        period: JournalingPeriod.month,
      ),
      throwsA(isA<InvalidJournalingGoalException>()),
    );
    final after = (await reference.get()).data()!;
    expect(after, before);
  });
}
