# Re-review: PR #120 — Store frequency goals and tracking entries

Pull request: https://github.com/kensodemann-projects/hypomnema/pull/120
Reviewed at: `af0c797`, with follow-up fixes checked at `1dbf0ed`, against `main` and issue #111
Previous review: `c1932c9`

## Summary

This re-review covers the full diff against `main`, with most attention on the changes made since the first review. **Recommendation: approve.** The blocker, all seven cleanup findings, and the one discussion question are resolved, the fixes introduced no new defects that I found, and the acceptance criteria in issue #111 are met. No findings remain open.

Checks run locally at `af0c797`: `make web` and `make check` succeeded, including 610 Flutter tests and 15 Firestore rules tests. The GitHub `format_analyze_test` check passed at `1dbf0ed`, with the tests running under `TZ=America/Chicago`.

**Before release:** run `make publish-indexes` before shipping a screen that lists tracking entries. This review did not check which indexes are deployed.

## Finding counts

These counts cover findings in this re-review. Resolved findings are listed separately below.

| Category                                   | Count |
| ------------------------------------------ | ----: |
| 🔒 Security concerns (immediate attention) |     0 |
| ⚡ Performance issues/optimizations        |     0 |
| 🧹 Code cleanup and maintainability        |     0 |
| 📚 Documentation gaps                      |     0 |
| ✅ Positive feedback                       |     2 |
| 🚨 Critical blockers                       |     0 |
| 💭 Questions for discussion                |     0 |
| **Total**                                  |     2 |

## Resolved findings

| Finding | Resolution |
| ------- | ---------- |
| BLK-001 | `firestore.indexes.json` defines the composite index for the entry `watch` query. `firebase.json` references it, `make publish-indexes` deploys it, and `CONTRIBUTING.md` documents it. |
| CLN-001 | Stored entry times are validated in UTC by the shared `isStoredLocalDateTime`. Regression tests cover both callers, and CI runs them in a zone with a daylight saving gap. |
| CLN-002 | Goal descriptions keep their line breaks. The one-line rule now applies only to the entry memo. |
| CLN-003 | `deleteFrequencyGoal` reads entries with `Source.server`, so it no longer relies on a partial local cache. |
| CLN-004 | Updating a missing entry throws `InvalidTrackingEntryException` in both the Firestore repository and the fake. The fake goal repository also refuses to delete `journaling`. |
| CLN-005 | Goals and journal share `lib/core/utils/calendar_date.dart` and `tryParseJournalingPeriod`. The three repository tests share `test/helpers/fake_firebase.dart`. The redundant `wall` comparison is gone. |
| CLN-006 | Tests cover the `provider` wiring, the `createdAt` tie-break, both signed-out streams, and the `journaling` guard on read, update, and delete. |
| CLN-007 | `calendar_date.dart` lives in `lib/core/utils/`. `JournalEntry` restores wall-clock strings with shared `isStoredLocalDateTime`, and a regression test covers the spring-forward gap time. |
| QST-001 | Deferred to issue #114, which builds the entry form. A [design note](https://github.com/kensodemann-projects/hypomnema/issues/114#issuecomment-8286814443) there says a memo-only edit must leave the stored time unchanged, and covers the repository, fake, form, and tests. |

## Findings

Numbering continues from the previous review, so an earlier tag never refers to a different finding.

### ✅ Positive feedback

**[POS-003]**

**Issue:** The CI time zone is set on the test step with a comment that explains why.

**Suggestion:** Keep the comment. Without it, the setting looks arbitrary and could be removed in a later cleanup.

**Why:** Under UTC, the regression tests for CLN-001 would pass even with the old code. This setting is what makes them useful in CI.

**[POS-004]**

**Issue:** The `journaling` guard tests check the stored document as well as the exception. The read and update tests compare its contents before and after, and the delete test confirms it still exists.

**Suggestion:** Use the same pattern for other operations that must refuse to write.

**Why:** A test that checks only the exception would still pass if the document were changed before the error was thrown.
