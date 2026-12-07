# PLAN-73 — Create the one journaling goal

Issue: [#73](https://github.com/kensodemann-projects/hypomnema/issues/73) (OPEN). Related to [#72](https://github.com/kensodemann-projects/hypomnema/issues/72).

There is no goals feature. `FirestoreJournalEntryRepository` stores journal entries at `users/{uid}/journalEntries`. `main` builds `MainApp` with `FirebaseAuthService`, `FirestoreJournalEntryRepository`, and `FirestorePromptRepository`. `_AuthGate` waits on `AuthService.signedIn` (Firebase `authStateChanges`), then shows `Shell` or `LoginScreen`. A restored session and a fresh sign-in both arrive as `signedIn == true`. `firestore.rules` lets that user read and write `users/{userId}/{document=**}`. `Shell` destinations are Dashboard, Journal, and Archive.

**Decisions**

- The goals repository is constructed in `main` and passed through `MainApp` and `_AuthGate`, the same way as `JournalEntryRepository`. `Shell` and `LoginScreen` keep their current constructors.
- The journaling goal is the document `users/{uid}/goals/journaling`. Its fields are `count` (int), `period` (`day`, `week`, or `month`), and `startDate` (`YYYY-MM-DD`).
- `JournalingGoal.id` is the constant `journaling`. `create` takes the clock instant only. `restore` takes `count`, `period`, and `startDate`. Neither method takes an id.
- `GoalRepository` has one method, `ensureJournalingGoal`. Creation stores count `1` and period `day`. The start date is the local calendar day of the repository clock. The method takes no start date, count, or period.
- `ensureJournalingGoal` reads and writes that document in one transaction. An existing document is returned with its stored count, period, and start date left as they are.
- The signed-in branch of `_AuthGate` mounts a private widget that calls `ensureJournalingGoal` from `initState` and still builds `Shell` on that frame. Signed-out and unresolved auth do not call it. A failed call is caught, leaves the shell up, and tries again the next time that signed-in widget mounts.
- `firestore.rules` stays as it is. Privacy for the new path is the existing `users/{userId}/{document=**}` match.

**Out of scope**

- Counting entries, judging periods, the dashboard panel, Journal progress, and changing the count or period (issues #74–#77), including target history.
- A control that creates, archives, or deletes this goal, and the Add Goal button.
- Any edit to `firestore.rules`, including a rule that denies delete.
- `provider`, the Mood Trend tab, and passing the goals repository into `Shell` or `LoginScreen`.

## Contract

- Path: `users/{uid}/goals/journaling`.
- A missing document is created with `count` `1`, `period` `day`, and `startDate` the local calendar day `YYYY-MM-DD`.
- A later `ensureJournalingGoal` leaves that document's `count`, `period`, and `startDate` unchanged.
- The signed-in shell still shows Dashboard, Journal, and Archive, and shows no control labeled `Add goal`, `Archive goal`, or `Delete goal`.

**File order**

| Order | Step       | Status | Files |
| ----- | ---------- | ------ | ----- |
| 1     | [STEP-001] | complete | `lib/features/goals/domain/journaling_goal.dart`, then `test/features/goals/domain/journaling_goal_test.dart` |
| 2     | [STEP-002] | complete | `lib/features/goals/data/goal_repository.dart`, then `test/features/goals/data/goal_repository_test.dart`, then `test/rules/journal_entries.test.js` |
| 3     | [STEP-003] | complete | `lib/main.dart`, then `lib/app/app.dart`, then `test/helpers/fake_goal_repository.dart`, then `test/app/app_test.dart` |

**Commit gate** — the human commits. A spot-check does not replace the gate.

```bash
make web
make check
```

`make check` already runs `flutter test` and the Firestore rules tests. Every commit-gate command must succeed with no warning or error before that commit, except the Firebase CLI notice that another emulator suite is already running for project `kws-hypomnema`. The rules tests start their own emulator on port 8180 while the dev suite stays on port 8080. That notice does not fail the gate.

## [STEP-001] Define the journaling goal

**Status:** complete

**Acceptance criteria:** A journaling goal's id is the constant `journaling`. A goal created from a clock instant has count 1, period day, and the local calendar day of that instant. Restoring accepts a count of at least 1 and a period of day, week, or month. An invalid value is rejected. Creation has no way to supply an id, a start date, a count, or a period. Restore has no way to supply an id.

**Files**

1. `lib/features/goals/domain/journaling_goal.dart` — `JournalingGoal`, `JournalingPeriod`, and `InvalidJournalingGoalException`.
2. `test/features/goals/domain/journaling_goal_test.dart` — creation and restore cases.

**Change**

Add a domain type with `id`, `count`, `period`, and `startDate`. `id` is the constant `JournalingGoal.id`, `journaling`. `JournalingPeriod` is `day`, `week`, or `month`.

`JournalingGoal.create` takes `now`. It stores count `1`, period `day`, and `startDate` as `YYYY-MM-DD` from `now.toLocal()`, using the calendar day only. `DateTime(2026, 12, 7, 0, 30)` and `DateTime(2026, 12, 7, 23, 30)` both produce `2026-12-07`.

`JournalingGoal.restore` takes `count`, `period`, and `startDate`. It accepts a count of at least 1, a period of day, week, or month, and a `YYYY-MM-DD` start date that round-trips to a real calendar day (the same style of check as `JournalEntry`'s stored local date). Any other value throws `InvalidJournalingGoalException`.

**Spot-check**

```bash
flutter test test/features/goals/domain/journaling_goal_test.dart
```

- Creation from a local instant on 7 December 2026 yields id `journaling`, count 1, period day, and start date `2026-12-07` at both 00:30 and 23:30.
- Restore accepts count 3 and period week with a valid start date, and the id is `journaling`.
- A count below 1, an unknown period, and a start date that is not a real `YYYY-MM-DD` day each throw `InvalidJournalingGoalException`.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase emulator notice named above.

**Commit:** the commit-gate commands succeed with no warning or error.

## [STEP-002] Store the one journaling goal

**Status:** complete

**Acceptance criteria:** For a signed-in user with no journaling goal, `ensureJournalingGoal` writes one document at `users/{uid}/goals/journaling` with count 1, period day, and the local calendar day of the clock. A second call returns the stored goal and leaves the document unchanged. The document stays under that user. Another user and a signed-out caller cannot read or write it. The rules file is unchanged.

**Files**

1. `lib/features/goals/data/goal_repository.dart` — `GoalRepository`, `FirestoreGoalRepository`, and `GoalRepositoryException`.
2. `test/features/goals/data/goal_repository_test.dart` — create, second call, user path, and invalid document.
3. `test/rules/journal_entries.test.js` — owner and non-owner access to `users/{uid}/goals/journaling`.

**Change**

`GoalRepository.ensureJournalingGoal` returns `Future<JournalingGoal>`. `FirestoreGoalRepository` takes `FirebaseFirestore`, `FirebaseAuth`, and an optional clock defaulting to `DateTime.now`, matching `FirestoreJournalEntryRepository`.

The method reads the signed-in uid and throws `GoalRepositoryException` when there is none, before any write. It runs a transaction on `users/{uid}/goals/journaling`. When the document is absent, it sets `count`, `period`, and `startDate` from `JournalingGoal.create` with the clock instant. The document id is `JournalingGoal.id`. When the document exists and matches the restore contract, it returns that goal and does not write. When the stored fields are invalid, it throws `InvalidJournalingGoalException` and does not write.

Add a second `describe` in `test/rules/journal_entries.test.js` for the journaling goal document `{ count: 1, period: "day", startDate: "2026-12-07" }`. The npm script already runs that file. Alice can create, read, and update `users/alice/goals/journaling`. Bob cannot read or write Alice's document. A signed-out caller cannot read or write it. Leave `firestore.rules` unchanged.

**Spot-check**

```bash
flutter test test/features/goals/data/goal_repository_test.dart
npm --prefix test/rules exec -- firebase --config firebase.rules-test.json emulators:exec --only firestore --project kws-hypomnema "npm --prefix test/rules test"
```

- A signed-in user and a clock of 7 December 2026 23:30 local stores one document under that uid with count 1, period `day`, and start date `2026-12-07`.
- A second ensure, with a later clock, against a document whose start date is `2026-01-02`, count is 3, and period is `week`, returns those stored values and leaves the snapshot unchanged.
- A missing user throws `GoalRepositoryException` and writes nothing. A document missing `startDate` throws `InvalidJournalingGoalException` and is left in place.
- The rules tests show the owner can read and write the goal document, and another user and a signed-out caller cannot.
- The rules spot-check may print the Firebase emulator notice named above and still pass.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase emulator notice named above.

**Commit:** the commit-gate commands succeed with no warning or error.

## [STEP-003] Create the goal when a signed-in user is present

**Status:** complete

**Acceptance criteria:** A restored signed-in session and a successful sign-in from the login screen each call `ensureJournalingGoal` once. The login screen, and the progress indicator shown before `signedIn` emits, do not call it. The signed-in shell still shows Dashboard, Journal, and Archive, with no control labeled `Add goal`, `Archive goal`, or `Delete goal`.

**Files**

1. `lib/main.dart` — construct `FirestoreGoalRepository` beside the journal repository and pass it to `MainApp`.
2. `lib/app/app.dart` — take `GoalRepository` on `MainApp` and `_AuthGate`, and call `ensureJournalingGoal` only on the signed-in branch.
3. `test/helpers/fake_goal_repository.dart` — `FakeGoalRepository` that records `ensureJournalingGoal` calls.
4. `test/app/app_test.dart` — pass the fake into every `MainApp`, and assert when ensure runs.

**Change**

In `main`, construct `FirestoreGoalRepository` with `FirebaseFirestore.instance` and `FirebaseAuth.instance` in the same `MainApp` construction that already builds `FirestoreJournalEntryRepository`. Add `required GoalRepository goals` to `MainApp` and `_AuthGate`, after `prompts` and before `versionLabel`.

On the signed-in branch, build a private stateful widget whose child is the existing `Shell`. Its `initState` starts `goals.ensureJournalingGoal` and catches a failed call so the error is not uncaught. The shell is built on that same frame. The unresolved and signed-out branches stay the progress indicator and `LoginScreen`, and they do not call ensure. `Shell` and `LoginScreen` keep their current parameters.

`FakeGoalRepository.ensureJournalingGoal` increments its call count synchronously, then returns a `JournalingGoal` created for 7 December 2026. Pass that fake to every `MainApp` in `test/app/app_test.dart`.

Hold one fake for each of these cases, at phone width `kDesktopLayoutMinWidth - 200`:

- `signedIn` emits true immediately: one ensure call, the phone shell is shown, and the shell has no text `Add goal`, `Archive goal`, or `Delete goal`.
- The existing login-then-sign-in test: zero ensure calls on the login screen, and one call after sign-in succeeds and the phone shell is shown.
- `signedIn` has not emitted, and `signedIn` emits false: zero ensure calls.

**Spot-check**

```bash
flutter test test/app/app_test.dart
```

- A restored signed-in session calls ensure once and shows the phone shell.
- Sign-in from the login screen calls ensure once, and the login screen itself does not.
- The progress indicator before `signedIn` emits, and the signed-out login screen, call ensure zero times.
- The signed-in shell shows no `Add goal`, `Archive goal`, or `Delete goal` text.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase emulator notice named above.

**Commit:** the commit-gate commands succeed with no warning or error.
