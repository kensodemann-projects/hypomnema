# PLAN-111 — Store frequency goals and tracking entries

Issue: [#111](https://github.com/kensodemann-projects/hypomnema/issues/111) (OPEN). Related to [#102](https://github.com/kensodemann-projects/hypomnema/issues/102).

`GoalRepository` only ensures and changes the journaling document at `users/{uid}/goals/journaling`. `JournalingGoal` stores `count`, `period`, `startDate`, and optional `changes`. `judgeCalendarPeriods` in `calendar_period.dart` judges day, week, and month periods from entry dates and the current count. Journal entries live at `users/{uid}/journalEntries` and store `localDateTime` plus `createdAt`. `AppServices` supplies `GoalRepository` with `provider`. `firestore.rules` already lets a signed-in user read and write `users/{userId}/{document=**}`. There is no frequency-goal type, no tracking-entry type, and no tracking-entries repository.

**Decisions**

- Frequency-goal persistence stays on `GoalRepository`. Tracking entries use a new `TrackingEntryRepository`.
- This task adds create, list, read, update, and delete for frequency goals and for a goal's tracking entries. Later screens call those methods.
- Domain create and restore accept a valid stored record. A past start date, an Upcoming goal, a future entry, the 7-day backdating limit, an entry before the start date, and the 24-hour edit window stay with later form and logging tasks.
- A frequency goal is a new document under `users/{uid}/goals`. The id is a Firestore auto-id and is never `journaling`. Fields are `name`, optional `description`, `type` (`frequency`), `count`, `period` (`day`, `week`, or `month`), `startDate` (`YYYY-MM-DD`), and `createdAt` (timestamp).
- `FrequencyGoal` reuses `JournalingPeriod`. Upcoming and Active are derived: Upcoming when the local day of `now` is before `startDate`, otherwise Active. Status is not stored.
- Tracking entries live at `users/{uid}/goals/{goalId}/entries/{entryId}`. Fields are `localDateTime` (`YYYY-MM-DDTHH:MM:SS`), optional `memo`, and `createdAt`. `save` takes the entered local date and time. `createdAt` comes from the repository clock.
- Period results, streaks, and Today are calculated from the goal's current count and the entries' local dates. Target history waits for feature 7.
- List order: frequency goals by `createdAt` ascending; entries newest first by `localDateTime`, then `createdAt`.
- Deleting a frequency goal also deletes that goal's entries subcollection.
- `firestore.rules` stays as it is. Emulator tests cover the new goal and entry documents.
- `AppServices` supplies `TrackingEntryRepository` beside `GoalRepository`. `main` constructs the Firestore implementations.

**Out of scope**

- Add Goal, dashboard panels, goal details, and the entry form, including Done and Add details (later tasks of #102).
- Start-date and entry date/time limits, Upcoming logging lock, and the 24-hour edit and delete window.
- Target history, other goal types, archive, and goal editing rules from feature 7.
- Any edit to `firestore.rules`.
- Renaming `JournalingPeriod` or changing journaling-goal storage.

## Contract

- Frequency goal path: `users/{uid}/goals/{goalId}`, with `goalId` not `journaling`.
- Stored frequency goal: `name` (trimmed, non-empty), optional `description`, `type` `frequency`, `count` at least 1, `period` `day`/`week`/`month`, `startDate` `YYYY-MM-DD`, `createdAt` timestamp.
- Entry path: `users/{uid}/goals/{goalId}/entries/{entryId}`.
- Stored entry: `localDateTime` `YYYY-MM-DDTHH:MM:SS`, optional one-line `memo`, `createdAt` timestamp.
- The journaling document remains `users/{uid}/goals/journaling` with its current fields.
- Upcoming when today is before `startDate`; Active on and after `startDate`.
- Today is true when any entry's local date equals the local day of `now`.
- A signed-in user can read and write only their own frequency goals and entries.

**File order**

| Order | Step       | Status | Files |
| ----- | ---------- | ------ | ----- |
| 1     | [STEP-001] | complete | `lib/features/goals/domain/frequency_goal.dart`, then `test/features/goals/domain/frequency_goal_test.dart` |
| 2     | [STEP-002] | complete | `lib/features/goals/domain/tracking_entry.dart`, then `test/features/goals/domain/tracking_entry_test.dart` |
| 3     | [STEP-003] | complete | `lib/features/goals/domain/frequency_goal_progress.dart`, then `test/features/goals/domain/frequency_goal_progress_test.dart` |
| 4     | [STEP-004] | complete | `lib/features/goals/data/goal_repository.dart`, then `test/features/goals/data/goal_repository_test.dart`, then `test/helpers/fake_goal_repository.dart`, then `test/rules/journal_entries.test.js` |
| 5     | [STEP-005] | complete | `lib/features/goals/data/tracking_entry_repository.dart`, then `test/features/goals/data/tracking_entry_repository_test.dart`, then `test/rules/journal_entries.test.js` |
| 6     | [STEP-006] | complete | `lib/app/app_services.dart`, then `lib/main.dart`, then `test/helpers/fake_tracking_entry_repository.dart`, then `test/helpers/app_services.dart` |

**Commit gate** — the agent commits each implementation step after the gate succeeds. A spot-check does not replace the gate.

```bash
make web
make check
```

`make check` already runs `flutter test` and the Firestore rules tests. Every commit-gate command must succeed with no warning or error before the agent commits that step, except the Firebase CLI notice that another emulator suite is already running for project `kws-hypomnema`. The rules tests start their own emulator on port 8180 while the dev suite stays on port 8080. That notice does not fail the gate.

## [STEP-001] Define the frequency goal

**Status:** complete

**Acceptance criteria:** A frequency goal created from a name, optional description, count, period, start date, and clock instant stores those values, type `frequency`, and `createdAt` in UTC. Restore accepts a stored record with those fields. Upcoming and Active follow the start date and the local day of `now`. An invalid name, count, period, start date, type, or description is rejected. The journaling id `journaling` is rejected as a frequency-goal id.

**Files**

1. `lib/features/goals/domain/frequency_goal.dart` — `FrequencyGoal`, `FrequencyGoalStatus`, and `InvalidFrequencyGoalException`.
2. `test/features/goals/domain/frequency_goal_test.dart` — create, restore, status, and rejection cases.

**Change**

Add `FrequencyGoal` with `id`, `name`, `description`, `count`, `period`, `startDate`, and `createdAt`. Reuse `JournalingPeriod`. `FrequencyGoalStatus` is `upcoming` or `active`.

`FrequencyGoal.create` takes `id`, `name`, optional `description`, `count`, `period`, `startDate`, and `now`. Trim `name` and `description`. Reject an empty id, the id `journaling`, an empty name, a count below 1, and a start date that is not a real `YYYY-MM-DD` day. An empty description becomes absent. `createdAt` is `now.toUtc()`. A start date before or after today is accepted.

`FrequencyGoal.restore` takes the stored fields, including `type` and `createdAt`. Accept `type` `frequency` only. Apply the same name, count, period, start date, and id checks.

`statusAt(now)` returns `upcoming` when `now.toLocal()`'s calendar day is before `startDate`, and `active` otherwise.

**Spot-check**

```bash
flutter test test/features/goals/domain/frequency_goal_test.dart
```

- Create with name `Exercise`, count 4, period week, and start date `2026-12-07` stores those values, type `frequency`, and UTC `createdAt`.
- A start date of `2026-12-08` is Upcoming on 7 December 2026 and Active on 8 December 2026.
- An empty name, count 0, unknown period, id `journaling`, and type other than `frequency` each throw `InvalidFrequencyGoalException`.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase emulator notice named above.

**Commit:** the agent commits after the commit-gate commands succeed with no warning or error.

## [STEP-002] Define the tracking entry

**Status:** complete

**Acceptance criteria:** A tracking entry stores the entered local date and time, an optional one-line memo, and UTC `createdAt`. Restore accepts that stored shape. An empty id, a bad local date-time, or a memo that is not one line is rejected. Revise can change the local date-time and memo and leaves `createdAt` unchanged.

**Files**

1. `lib/features/goals/domain/tracking_entry.dart` — `TrackingEntry` and `InvalidTrackingEntryException`.
2. `test/features/goals/domain/tracking_entry_test.dart` — create, restore, revise, and rejection cases.

**Change**

Add `TrackingEntry` with `id`, `localDateTime`, optional `memo`, and `createdAt`.

`TrackingEntry.create` takes `id`, the entered local `DateTime`, optional `memo`, and `now`. Format `localDateTime` as `YYYY-MM-DDTHH:MM:SS` from that local value, matching `JournalEntry`. Trim `memo`. An empty memo becomes absent. Reject an empty id, a memo that contains a newline, and a local date-time that does not round-trip. `createdAt` is `now.toUtc()`. The entered local date and time may differ from `now`.

`TrackingEntry.restore` takes stored `id`, `localDateTime`, optional `memo`, and `createdAt`, and applies the same checks.

`revise` takes a new local `DateTime` and optional memo, keeps `id` and `createdAt`, and rechecks the local date-time and memo.

**Spot-check**

```bash
flutter test test/features/goals/domain/tracking_entry_test.dart
```

- Create with local time `2026-12-07 21:15:00` and clock `2026-12-08 09:00:00` stores `localDateTime` `2026-12-07T21:15:00` and UTC `createdAt` from the clock.
- A blank memo is absent. A memo with a newline throws `InvalidTrackingEntryException`.
- Revise changes `localDateTime` and `memo` and leaves `createdAt` unchanged.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase emulator notice named above.

**Commit:** the agent commits after the commit-gate commands succeed with no warning or error.

## [STEP-003] Calculate frequency progress from entries

**Status:** complete

**Acceptance criteria:** Period results, current and longest streaks, current-period count, and Today are calculated from the goal's current count, period, start date, and the entries' local dates. An Upcoming goal has no judged periods. Extra entries in a met period still count. Nothing in this step writes Firestore.

**Files**

1. `lib/features/goals/domain/frequency_goal_progress.dart` — `FrequencyGoalProgress` and the calculation from a goal, `now`, and entries.
2. `test/features/goals/domain/frequency_goal_progress_test.dart` — current count, streaks, partial first period, Upcoming, and Today.

**Change**

Add `frequencyGoalProgress` that takes a `FrequencyGoal`, `now`, and a list of `TrackingEntry`. Map each entry to the calendar date of `localDateTime` with `calendarDateFromDateTime`. Call `judgeCalendarPeriods` with the goal's current `count`, `period`, and `startDate`. Return status from `statusAt`, the judged periods, current and longest streaks, the current period's entry count, and `loggedToday`.

`loggedToday` is true when any entry's local date equals the local calendar day of `now`. When the goal is Upcoming, `judgeCalendarPeriods` already returns no periods and streaks of 0; keep that result.

Each period is judged against the current count. Do not read or write a target history.

**Spot-check**

```bash
flutter test test/features/goals/domain/frequency_goal_progress_test.dart
```

- A weekly count of 4 with four entries this week is met, and a fifth entry still counts as 5.
- Today is true when an entry is dated today and false when every entry is dated earlier.
- An Upcoming goal returns status Upcoming, no periods, and streaks of 0.
- A first week that starts mid-week and misses the count is partial.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase emulator notice named above.

**Commit:** the agent commits after the commit-gate commands succeed with no warning or error.

## [STEP-004] Store frequency goals

**Status:** complete

**Acceptance criteria:** A signed-in user can create, list, read, update, and delete frequency goals under `users/{uid}/goals`. Creation stores the contract fields and a new document id. Listing returns frequency goals in `createdAt` order and omits the journaling document. The journaling document stays `journaling`. Another user and a signed-out caller cannot read or write a frequency goal. `ensureJournalingGoal` still reads and writes only the journaling document.

**Files**

1. `lib/features/goals/data/goal_repository.dart` — frequency-goal methods on `GoalRepository` and `FirestoreGoalRepository`.
2. `test/features/goals/data/goal_repository_test.dart` — create, list, read, update, delete, journaling isolation, signed-out, and invalid document.
3. `test/helpers/fake_goal_repository.dart` — implement the new `GoalRepository` methods so widget tests still compile.
4. `test/rules/journal_entries.test.js` — owner and non-owner access to a frequency goal document.

**Change**

Add to `GoalRepository`:

- `createFrequencyGoal` with name, optional description, count, period, and start date.
- `readFrequencyGoal` by id.
- `watchFrequencyGoals` as a stream of frequency goals ordered by `createdAt` ascending.
- `updateFrequencyGoal` with id, name, optional description, count, period, and start date.
- `deleteFrequencyGoal` by id.

`FirestoreGoalRepository` uses the signed-in uid and throws `GoalRepositoryException` when there is none. Create writes a new auto-id document with the contract fields and `createdAt` from the clock. Read and list skip `JournalingGoal.id` and parse only `type` `frequency`. Update rewrites the editable stored fields and leaves `type` and `createdAt`. Delete removes the goal document and every document in its `entries` subcollection. A missing or invalid frequency document throws `InvalidFrequencyGoalException` and is left in place. `ensureJournalingGoal` and `saveJournalingGoalChange` keep their current paths and fields.

`FakeGoalRepository` implements the new methods with in-memory frequency goals so existing widget tests still build.

Add a `describe` in `test/rules/journal_entries.test.js` for a frequency goal document at `users/alice/goals/goal-1`. Alice can create, read, update, and delete it. Bob and a signed-out caller cannot. Leave `firestore.rules` unchanged.

**Spot-check**

```bash
flutter test test/features/goals/data/goal_repository_test.dart
npm --prefix test/rules exec -- firebase --config firebase.rules-test.json emulators:exec --only firestore --project kws-hypomnema "npm --prefix test/rules test"
```

- Create stores `users/user-1/goals/{autoId}` with `type` `frequency`, the given name, count, period, start date, and `createdAt`. The journaling document is unchanged.
- Watch lists two frequency goals in creation order and does not include `journaling`.
- Update changes name and count. Delete removes the goal and its entries.
- A signed-out caller throws `GoalRepositoryException` and writes nothing.
- The rules tests show the owner can read and write the frequency goal, and another user and a signed-out caller cannot.
- The rules spot-check may print the Firebase emulator notice named above and still pass.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase emulator notice named above.

**Commit:** the agent commits after the commit-gate commands succeed with no warning or error.

## [STEP-005] Store tracking entries

**Status:** complete

**Acceptance criteria:** A signed-in user can create, list, read, update, and delete entries in a frequency goal's `entries` subcollection. Save stores the entered local date and time, optional memo, and `createdAt`. List is newest first. Another user and a signed-out caller cannot read or write those entries.

**Files**

1. `lib/features/goals/data/tracking_entry_repository.dart` — `TrackingEntryRepository`, `FirestoreTrackingEntryRepository`, and `TrackingEntryRepositoryException`.
2. `test/features/goals/data/tracking_entry_repository_test.dart` — save, list, read, update, delete, path, signed-out, and invalid document.
3. `test/rules/journal_entries.test.js` — owner and non-owner access to an entry document.

**Change**

Add `TrackingEntryRepository` with `save`, `read`, `watch`, `update`, and `delete`, each taking the goal id. `save` takes the entered local date and time and optional memo. `watch` emits that goal's entries newest first by `localDateTime`, then `createdAt`.

`FirestoreTrackingEntryRepository` takes `FirebaseFirestore`, `FirebaseAuth`, and an optional clock defaulting to `DateTime.now`. It writes `users/{uid}/goals/{goalId}/entries/{entryId}` with a new auto-id. Store `localDateTime`, `createdAt` as a timestamp, and `memo` only when present. Update rewrites `localDateTime` and `memo` and leaves `createdAt`. A signed-out caller throws `TrackingEntryRepositoryException`. A missing or invalid document throws `InvalidTrackingEntryException` and is left in place.

Add a `describe` in `test/rules/journal_entries.test.js` for `users/alice/goals/goal-1/entries/entry-1`. Alice can create, read, update, and delete it. Bob and a signed-out caller cannot. Leave `firestore.rules` unchanged.

**Spot-check**

```bash
flutter test test/features/goals/data/tracking_entry_repository_test.dart
npm --prefix test/rules exec -- firebase --config firebase.rules-test.json emulators:exec --only firestore --project kws-hypomnema "npm --prefix test/rules test"
```

- Save with an entered local time of yesterday stores that `localDateTime` and the clock `createdAt` under `users/user-1/goals/{goalId}/entries/{entryId}`.
- Watch returns two entries newest first.
- Update changes memo and local date-time. Delete removes the entry.
- A signed-out caller throws `TrackingEntryRepositoryException` and writes nothing.
- The rules tests show the owner can read and write the entry, and another user and a signed-out caller cannot.
- The rules spot-check may print the Firebase emulator notice named above and still pass.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase emulator notice named above.

**Commit:** the agent commits after the commit-gate commands succeed with no warning or error.

## [STEP-006] Supply the tracking-entries repository with provider

**Status:** complete

**Acceptance criteria:** `provider` supplies `GoalRepository` and `TrackingEntryRepository`. `main` constructs `FirestoreTrackingEntryRepository`. Existing screens still build. No screen lists or edits frequency goals or tracking entries yet.

**Files**

1. `lib/app/app_services.dart` — take `TrackingEntryRepository` and provide it.
2. `lib/main.dart` — construct `FirestoreTrackingEntryRepository` and pass it to `AppServices`.
3. `test/helpers/fake_tracking_entry_repository.dart` — in-memory fake for widget tests.
4. `test/helpers/app_services.dart` — default the fake so existing tests still build.

**Change**

Add `required TrackingEntryRepository trackingEntries` to `AppServices` and provide it with `Provider<TrackingEntryRepository>.value`. In `main`, construct `FirestoreTrackingEntryRepository` with `FirebaseFirestore.instance` and `FirebaseAuth.instance` and pass it into `AppServices`.

`TestAppServices` takes an optional `TrackingEntryRepository` and otherwise uses `FakeTrackingEntryRepository`. Existing widget tests keep their current constructors.

Do not add dashboard, Add Goal, or details UI in this step.

**Spot-check**

```bash
flutter test test/app/app_test.dart test/app/shell_test.dart test/app/dashboard_screen_test.dart
```

- The signed-in shell still shows Dashboard, Journal, and Archive.
- The dashboard still shows the journaling panel and no frequency-goal panel.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase emulator notice named above.

**Commit:** the agent commits after the commit-gate commands succeed with no warning or error.
