# Review of pull request 82

## Summary

Reviewed the `main` diff for [#82](https://github.com/kensodemann-projects/hypomnema/pull/82) (journaling goal domain, Firestore ensure, signed-in wiring, repository and rules tests). Approve. Creation is one transactional document at `users/{uid}/goals/journaling`, an existing document is left as stored, and the shell calls ensure only after sign-in. Two test gaps are worth closing before this path is load-bearing for the dashboard: the signed-out test cannot see a goals write, and nothing exercises the shell when ensure fails. One open question is whether a failed ensure should retry in the same signed-in visit.

## Finding counts

| Category                                   | Count |
| ------------------------------------------ | ----: |
| 🔒 Security concerns (immediate attention) |     0 |
| ⚡ Performance issues/optimizations        |     0 |
| 🧹 Code cleanup and maintainability        |     2 |
| 📚 Documentation gaps                      |     0 |
| ✅ Positive feedback                       |     2 |
| 🚨 Critical blockers                       |     0 |
| 💭 Questions for discussion                |     1 |
| **Total**                                  |     **5** |

## Findings

### 🧹 Code cleanup and maintainability

[CLN-001]

**Issue:** The signed-out repository test claims nothing is written, then lists the `users` collection. In `fake_cloud_firestore` 4.5.0 that listing only returns documents saved at `users/{id}`. A write to `users/{uid}/goals/journaling` does not save the parent user document, so `users.docs` stays empty even when the goal document exists.

**Suggestion:** Assert through the goals collection, which is the path `ensureJournalingGoal` writes. `collectionGroup` covers any uid, which matters here because a signed-out caller has no uid to hardcode.

```dart
final goals = await firestore.collectionGroup('goals').get();
expect(goals.docs, isEmpty);
```

**Why:** The create test already reads `users/user-1/goals/journaling` and would fail if that document were missing. This negative test is the one that is supposed to fail if a signed-out ensure stores a goal, and the current assertion would still pass. `MockCollectionReference.get` keeps a document only when `hasSavedDocument` is true for that path; `collectionGroup` consults `docsData`, which `set` fills for the goal document itself.

[CLN-002]

**Issue:** `_SignedInShell` catches every `ensureJournalingGoal` failure so the shell still builds, and no test takes that path. `FakeGoalRepository` always returns a goal. Removing the `try`/`catch` would leave an uncaught async error that the current `app_test` cases never provoke.

**Suggestion:** Add a repository double that throws, pump a restored signed-in `MainApp` at phone width, and expect the phone shell. Flutter's test binding fails the case if the error escapes.

```dart
class ThrowingGoalRepository implements GoalRepository {
  @override
  Future<JournalingGoal> ensureJournalingGoal() {
    throw const GoalRepositoryException();
  }
}

// phone width: Size(kDesktopLayoutMinWidth - 200, 800)
// signedIn emits true
// expectPhoneShellExists()
```

Keep the double in `test/app/app_test.dart` unless a second test file needs it.

**Why:** The catch is the behavior that lets a restored session show Dashboard, Journal, and Archive when Firestore rejects the transaction. The success tests lock call counts. They do not lock that a failure stays inside the widget.

### ✅ Positive feedback

[POS-001]

**Issue:** `JournalingGoal` keeps creation and restore on opposite sides of the contract. `create` takes the clock only and stores count 1, period day, and the local calendar day. `restore` is the only way in for stored count, period, and start date.

**Suggestion:** Keep that split. `JournalingGoal.id` stays the constant `journaling`, and instances do not carry their own id. The start-date check round-trips `YYYY-MM-DD` through `DateTime` the same way journal entries round-trip a stored local date, so `2026-02-31`, a non-leap `2026-02-29`, and `2024-02-29` are all decided by one predicate. The domain tests cover both edges of 7 December 2026, count below 1, unknown periods, and those dates.

**Why:** Callers cannot invent an id, a backdated start, or a different count at creation time. Invalid stored values fail in the domain type instead of a special case in the repository.

[POS-002]

**Issue:** `FirestoreGoalRepository.ensureJournalingGoal` reads the signed-in uid before it builds a reference, then creates or returns the one `journaling` document inside a transaction. `main` constructs that repository beside the journal repository and passes it through `MainApp` and `_AuthGate`. `Shell` and `LoginScreen` keep their existing constructors.

**Suggestion:** Keep the transaction and the signed-in-only call site. On a missing document the transaction writes `count`, `period`, and `startDate` from `JournalingGoal.create`. On a valid document it returns the stored values and does not write. A wrong field type or a failed `restore` throws `InvalidJournalingGoalException` with no write. `_SignedInShell.initState` starts the call; the progress indicator and the login screen do not. The rules tests give Alice create, read, and update on `users/alice/goals/journaling`, and they deny Bob and a signed-out caller, with `firestore.rules` unchanged.

**Why:** Two signed-in devices racing a missing document collapse to one write, because the loser retries, sees the document, and returns it. Owner privacy stays the existing `users/{userId}/{document=**}` match. The widget tests record one ensure after a restored session and after a successful sign-in, and zero while auth is unresolved or signed out. The phone shell assertion still requires Dashboard, Journal, and Archive, and no Add goal, Archive goal, or Delete goal control.

### 💭 Questions for discussion

[QST-001]

**Issue:** A failed ensure is retried only the next time `_SignedInShell` mounts. `initState` starts the future, the `catch` discards the error, and `StreamBuilder` keeps that `State` while `signedIn` stays true. `FirebaseFirestore.runTransaction` must run online; an offline read fails and the commit fails. A permanently invalid stored document fails the same way, with no write and no signal.

**Suggestion:** Decide whether the next mount is the retry you want before the dashboard reads this document. If a visit that starts offline should still create the goal once the device is online, schedule another attempt from this state instead of waiting for sign-out or a new process. If the next mount is enough, leave the `catch` as it is.

**Why:** The shell stays up either way, which matches the signed-in behavior under test. A session that loses the first transaction keeps `users/{uid}/goals/journaling` missing until `_SignedInShell` is disposed. Later tasks that assume the document exists will see that gap on the same visit.
