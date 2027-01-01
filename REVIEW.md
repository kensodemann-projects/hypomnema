# Review: PR #120 — Store frequency goals and tracking entries

Pull request: https://github.com/kensodemann-projects/hypomnema/pull/120
Reviewed at: `c1932c9`, against `main` and issue #111

## Summary

This review covers the frequency-goal and tracking-entry domain models, progress calculation, Firestore repositories, `provider` wiring, test fakes, and rules tests. **Recommendation: request changes.** The structure follows the existing journal and journaling-goal code, and the ownership boundary is well tested. One item should be fixed before merge: the tracking-entry `watch` query needs a composite index that the repository does not define, and the emulator and fakes cannot reveal that. Two correctness problems are also worth fixing while nothing calls this code yet: stored entry times are validated against the reading device's time zone, and multi-line goal descriptions are rejected although the mockups use a text area. The remaining findings concern offline deletion, duplication, and test gaps.

Checks run locally: `flutter analyze` reported no issues, all 600 Flutter tests passed, and all 15 Firestore rules tests passed. `make web` and `make format-check` were not run. The GitHub `format_analyze_test` check was still pending when this was written.

## Finding counts

| Category                                   | Count |
| ------------------------------------------ | ----: |
| 🔒 Security concerns (immediate attention) |     0 |
| ⚡ Performance issues/optimizations        |     0 |
| 🧹 Code cleanup and maintainability        |     6 |
| 📚 Documentation gaps                      |     0 |
| ✅ Positive feedback                       |     2 |
| 🚨 Critical blockers                       |     1 |
| 💭 Questions for discussion                |     0 |
| **Total**                                  |     9 |

## Findings

### 🧹 Code cleanup and maintainability

**[CLN-001]**

**Status:** ✅ Complete. `_isStoredLocalDateTime` in `tracking_entry.dart` and `_isDateTime` in `calendar_period.dart` now validate in UTC, each with a regression test. CI runs the tests with `TZ=America/Chicago` so those tests can fail there. The same older check in `JournalEntry` is unchanged and remains a possible follow-up.

**Issue:** `_isStoredLocalDateTime` in `lib/features/goals/domain/tracking_entry.dart` (lines 110-124) validates a stored wall-clock time by building a local `DateTime`. The result depends on the time zone of the device reading the entry. A time that falls in that zone's spring-forward gap is shifted by an hour, no longer matches, and is rejected.

Restoring `2027-03-14T02:30:00` under different `TZ` values gave:

| Time zone         | Result                                 |
| ----------------- | -------------------------------------- |
| `UTC`             | accepted                               |
| `America/Phoenix` | accepted                               |
| `America/Chicago` | throws `InvalidTrackingEntryException` |

An entry logged at 2:30 AM in Phoenix is therefore unreadable in Chicago. Because `watch` maps every document in the snapshot, that one entry turns the goal's whole list into a stream error.

**Suggestion:** Validate the calendar and clock fields in UTC, which has no gaps:

```dart
final parsed = DateTime.utc(
  int.parse(match[1]!),
  int.parse(match[2]!),
  int.parse(match[3]!),
  int.parse(match[4]!),
  int.parse(match[5]!),
  int.parse(match[6]!),
);
return _formatLocalDateTime(parsed) == value;
```

Make the same change to `_isDateTime` in `calendar_period.dart`. That function predates this pull request, but `frequencyGoalProgress` now calls it through `calendarDateFromDateTime`, so fixing only `TrackingEntry` would move the failure there. `JournalEntry` has the same older check and could follow separately. A regression test only exercises this when it runs under a zone with a gap, such as `TZ=America/Chicago`.

**Why:** The issue asks for the local date and time as entered. Whether that value is valid should not depend on where it is read.

**[CLN-002]**

**Issue:** `_normalizeDescription` in `lib/features/goals/domain/frequency_goal.dart` (lines 106-118) throws when a description contains a newline. Issue #111 limits only the entry memo to one line. Both `goal-add-frequency.html` mockups use a multi-row `<textarea>` for the description, with the placeholder "Optional. Your own rules for this goal."

**Suggestion:** Remove the newline check from `_normalizeDescription` and keep the one in `_normalizeMemo`. Replace the test that expects a multi-line description to be rejected with one that expects it to be preserved.

**Why:** With the planned form, pressing Enter in the description would make saving the goal fail with a generic "Invalid frequency goal."

**[CLN-003]**

**Issue:** `deleteFrequencyGoal` in `lib/features/goals/data/goal_repository.dart` (lines 223-236) finds the entries to delete with a default `get()`. On platforms with Firestore persistence enabled, that call can fall back to the local cache when the device is offline. The cache may hold only some of the entries. The batch then deletes the goal and the cached entries once it syncs, leaving the other entries behind. This comes from reading the code and was not reproduced.

**Suggestion:** Require a server read, so an offline delete fails before anything is changed:

```dart
final entries = await reference
    .collection('entries')
    .get(const GetOptions(source: Source.server));
```

**Why:** Firestore does not delete a subcollection with its parent. Orphaned entries would stay in the user's data with no goal through which the app could reach them.

**Documentation:** https://firebase.google.com/docs/firestore/manage-data/enable-offline

**[CLN-004]**

**Issue:** Updating a tracking entry that no longer exists behaves differently in the real repository and the fake. `FirestoreTrackingEntryRepository.update` lets Firestore's not-found `FirebaseException` escape, while `FakeTrackingEntryRepository.update` throws `InvalidTrackingEntryException`. `FakeGoalRepository` also differs: deleting the id `journaling` succeeds silently, while the Firestore version throws `InvalidFrequencyGoalException`.

**Suggestion:** Choose one contract for each case and match it in both implementations. For the entry update, translate the not-found error:

```dart
try {
  await _entries(uid, goalId).doc(entry.id).update(data);
} on FirebaseException catch (error) {
  if (error.code == 'not-found') {
    throw const InvalidTrackingEntryException();
  }
  rethrow;
}
```

Add the `JournalingGoal.id` guard to the fake's delete.

**Why:** Later screen tests will use these fakes. Error handling that passes against the fake should also work against Firestore.

**[CLN-005]**

**Issue:** The pull request adds more copies of existing helpers:

- `_formatLocalDate` is now in `journaling_goal.dart`, `frequency_goal.dart`, and `frequency_goal_progress.dart`, and `calendar_period.dart` has the same logic as `_formatDate`.
- `_isCalendarDate` and `_tryParsePeriod` are copied from `journaling_goal.dart` into `frequency_goal.dart`.
- `_FakeUser` and `_FakeFirebaseAuth` in `tracking_entry_repository_test.dart` repeat the versions in the goal and journal repository tests. The project rules ask for one shared fake in `test/helpers/` when more than one test file uses it.

Separately, the `wall` comparison in `_storedLocalDateTimeFromLocal` (`tracking_entry.dart`, lines 70-90) appears redundant. `local` is already a valid local time, so rebuilding it from its own fields should give the same date.

**Suggestion:** Move the date helpers into one file in `lib/features/goals/domain/` and the auth fakes into `test/helpers/`. Reduce `_storedLocalDateTimeFromLocal` to `_formatLocalDateTime(localDateTime.toLocal())`.

**Why:** CLN-001 shows the cost: the same validation fix is needed in several files. Later goal types will need these helpers too.

**[CLN-006]**

**Issue:** Some behavior added here has no direct test:

- `AppServices` supplying `TrackingEntryRepository`, which is an acceptance criterion. No test reads it from the widget tree.
- The `createdAt` tie-break in `TrackingEntryRepository.watch` when two entries share a `localDateTime`.
- The signed-out error from `watchFrequencyGoals` and from the entry `watch`.
- Rejection of the id `journaling` by `readFrequencyGoal`, `updateFrequencyGoal`, and `deleteFrequencyGoal`.

**Suggestion:** Add a small widget test that reads `TrackingEntryRepository` from context, and one repository test for each remaining case. The `journaling` delete test should also assert that the document still exists.

**Why:** The `journaling` guard on delete is what prevents a wrong id from removing the user's journaling goal, so it deserves a regression test.

### ✅ Positive feedback

**[POS-001]**

**Issue:** The rules tests cover the new goal and entry documents for the owner, another signed-in user, and a signed-out person.

**Suggestion:** Keep this pattern for later goal types. Testing the nested `entries` path explicitly is especially useful, because access there depends on the recursive `{document=**}` match.

**Why:** It directly verifies the privacy acceptance criterion and would catch a later rules change that narrowed or widened access.

**[POS-002]**

**Issue:** `frequencyGoalProgress` is a pure function built on `judgeCalendarPeriods`, with `now` passed in. Status, period results, streaks, and Today are derived and never stored.

**Suggestion:** Keep this separation when target history arrives in feature 7.

**Why:** Both goal kinds share one set of period and streak rules, and an edited or backdated entry cannot leave a stale stored result.

### 🚨 Critical blockers

**[BLK-001]**

**Status:** ✅ Complete. Resolved with option 1: the index is defined in `firestore.indexes.json`, referenced from `firebase.json`, deployed by `make publish-indexes`, and documented in `CONTRIBUTING.md`. The index still has to be published before a release that uses `watch`.

**Issue:** `FirestoreTrackingEntryRepository.watch` (`lib/features/goals/data/tracking_entry_repository.dart`, lines 83-86) orders by two fields:

```dart
.orderBy('localDateTime', descending: true)
.orderBy('createdAt', descending: true)
```

Production Firestore needs a composite index for that query. The repository has no `firestore.indexes.json`, `firebase.json` does not reference one, and `make publish-rules` deploys only rules. Without the index, the stream fails with `failed-precondition`. The Firestore emulator does not track compound indexes and runs any valid query, so local runs and the current tests cannot catch this. I did not check whether an index was created by hand in the Firebase console.

**Suggestion:** Either of these resolves it.

1. Define the index in the repository. Add `firestore.indexes.json`:

   ```json
   {
     "indexes": [
       {
         "collectionGroup": "entries",
         "queryScope": "COLLECTION",
         "fields": [
           { "fieldPath": "localDateTime", "order": "DESCENDING" },
           { "fieldPath": "createdAt", "order": "DESCENDING" }
         ]
       }
     ],
     "fieldOverrides": []
   }
   ```

   Then add `"indexes": "firestore.indexes.json"` to the `firestore` section of `firebase.json`, add a deploy target that includes `firestore:indexes`, and document it beside `make publish-rules` in `CONTRIBUTING.md`. Deploy the index before releasing a screen that uses `watch`.

2. Avoid the index. Order by `localDateTime` only, and apply the `createdAt` tie-break in Dart after mapping the snapshot. This is the smaller change, and it suits a query that already loads every entry for the goal.

**Why:** No screen calls `watch` yet, so merging would not break the app today. The first screen that does would work in development and fail in production.

**Documentation:** https://firebase.google.com/docs/firestore/query-data/indexing and https://firebase.google.com/docs/emulator-suite/connect_firestore#indexes
