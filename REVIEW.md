# Re-review: PR #120 — Store frequency goals and tracking entries

Pull request: https://github.com/kensodemann-projects/hypomnema/pull/120
Reviewed at: `af0c797`, against `main` and issue #111
Previous review: `c1932c9`

## Summary

This re-review covers the full diff against `main`, with most attention on the changes made since the first review. **Recommendation: approve**, once the GitHub check passes. The blocker and all six cleanup findings are resolved, the fixes introduced no new defects that I found, and the acceptance criteria in issue #111 are met. Two non-blocking items remain, both about wall-clock times that fall in a daylight saving gap: an older check in `JournalEntry` that this pull request does not touch, and a question about how a later form will edit an entry's time.

Checks run locally at `af0c797`: `make web` and `make check` succeeded, including 610 Flutter tests and 15 Firestore rules tests. The GitHub `format_analyze_test` check was still pending when this was written. It will be the first check of this commit with `TZ=America/Chicago` on the CI runner.

**Before release:** run `make publish-indexes` before shipping a screen that lists tracking entries. This review did not check which indexes are deployed.

## Finding counts

These counts cover findings in this re-review. Resolved findings are listed separately below.

| Category                                   | Count |
| ------------------------------------------ | ----: |
| 🔒 Security concerns (immediate attention) |     0 |
| ⚡ Performance issues/optimizations        |     0 |
| 🧹 Code cleanup and maintainability        |     1 |
| 📚 Documentation gaps                      |     0 |
| ✅ Positive feedback                       |     2 |
| 🚨 Critical blockers                       |     0 |
| 💭 Questions for discussion                |     1 |
| **Total**                                  |     4 |

## Resolved from the previous review

| Finding | Resolution |
| ------- | ---------- |
| BLK-001 | `firestore.indexes.json` defines the composite index for the entry `watch` query. `firebase.json` references it, `make publish-indexes` deploys it, and `CONTRIBUTING.md` documents it. |
| CLN-001 | Stored entry times are validated in UTC by the shared `isStoredLocalDateTime`. Regression tests cover both callers, and CI runs them in a zone with a daylight saving gap. |
| CLN-002 | Goal descriptions keep their line breaks. The one-line rule now applies only to the entry memo. |
| CLN-003 | `deleteFrequencyGoal` reads entries with `Source.server`, so it no longer relies on a partial local cache. |
| CLN-004 | Updating a missing entry throws `InvalidTrackingEntryException` in both the Firestore repository and the fake. The fake goal repository also refuses to delete `journaling`. |
| CLN-005 | The goal models share `calendar_date.dart` and `tryParseJournalingPeriod`. The three repository tests share `test/helpers/fake_firebase.dart`. The redundant `wall` comparison is gone. |
| CLN-006 | Tests cover the `provider` wiring, the `createdAt` tie-break, both signed-out streams, and the `journaling` guard on read, update, and delete. |

## Findings

Numbering continues from the previous review, so an earlier tag never refers to a different finding.

### 🧹 Code cleanup and maintainability

**[CLN-007]**

**Issue:** `JournalEntry` still has the time zone problem that CLN-001 fixed for tracking entries. `_isStoredLocalDateTime` in `lib/features/journal/domain/journal_entry.dart` builds a local `DateTime`. Restoring a journal entry stored as `2027-03-14T02:30:00` is accepted under `TZ=UTC` and throws `InvalidJournalEntryException` under `TZ=America/Chicago`. This predates the pull request, which does not change that file, so it does not block the merge.

**Suggestion:** Open a separate bug and change `DateTime(` to `DateTime.utc(` in that function, with a regression test. The CI time zone setting added here means the test can fail there. If the fix should reuse `isStoredLocalDateTime`, move `calendar_date.dart` to `lib/core/utils/` first, so the journal feature does not depend on the goals feature for a general date helper.

**Why:** `FirestoreJournalEntryRepository.watch` maps every document in the snapshot, so one such entry makes the whole journal stream fail on that device. Unlike tracking entries, the journal is already in use.

### ✅ Positive feedback

**[POS-003]**

**Issue:** The CI time zone is set on the test step with a comment that explains why.

**Suggestion:** Keep the comment. Without it, the setting looks arbitrary and could be removed in a later cleanup.

**Why:** Under UTC, the regression tests for CLN-001 would pass even with the old code. This setting is what makes them useful in CI.

**[POS-004]**

**Issue:** The `journaling` guard tests check the stored document as well as the exception. The read and update tests compare its contents before and after, and the delete test confirms it still exists.

**Suggestion:** Use the same pattern for other operations that must refuse to write.

**Why:** A test that checks only the exception would still pass if the document were changed before the error was thrown.

### 💭 Questions for discussion

**[QST-001]**

**Issue:** How should the later entry form edit only a memo? `TrackingEntryRepository.update` and `TrackingEntry.revise` require a `DateTime`, while the stored value is wall-clock text. A form would have to parse that text into a local `DateTime` and pass it back. For a time in the reading device's daylight saving gap, that changes the value. Under `TZ=America/Chicago`, revising only the memo of an entry stored at `2027-03-14T02:30:00` moved it to `2027-03-14T03:30:00`.

**Suggestion:** Decide this when the entry form is built. One option is to make the time optional and keep the stored text when it is omitted:

```dart
TrackingEntry revise({DateTime? localDateTime, String? memo}) {
  return TrackingEntry._(
    id: id,
    localDateTime: localDateTime == null
        ? this.localDateTime
        : _storedLocalDateTimeFromLocal(localDateTime),
    memo: _normalizeMemo(memo),
    createdAt: createdAt,
  );
}
```

`TrackingEntryRepository.update` and its fake would need the same optional parameter.

**Why:** The case is rare and nothing calls `update` yet, so it does not need to hold up this pull request. Correcting a memo should still not change when the activity was logged.
