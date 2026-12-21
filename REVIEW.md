# Pull request review

PR: [#90 Change the journaling goal count and period](https://github.com/kensodemann-projects/hypomnema/pull/90)

## Summary

Reviewed the resulting diff of PR #90 against `main` (issue #77): the Journaling Goal change form, preview, persistence of setting history, and reconstructed periods for history, the Journal pill, and the dashboard. The two §6.5 worked examples, same-day replace/drop, interrupted ranges, and phone/desktop preview copy are in place, and saves stay on the signed-in user's goal document. Request changes: after a larger-to-smaller period change, a mid-period first week is marked Missed instead of Partial, and the preview's interrupted/leftover ranges ignore the current setting's start date.

## Finding counts

| Category                                   | Count |
| ------------------------------------------ | ----: |
| 🔒 Security concerns (immediate attention) |     0 |
| ⚡ Performance issues/optimizations        |     0 |
| 🧹 Code cleanup and maintainability        |     4 |
| 📚 Documentation gaps                      |     0 |
| ✅ Positive feedback                       |     3 |
| 🚨 Critical blockers                       |     2 |
| 💭 Questions for discussion                |     1 |
| **Total**                                  |    10 |

## Findings

[CLN-001]

**Status:** complete

**Issue:** `lib/features/journal/ui/journal_screen.dart` is now about 2,076 lines. Change-preview copy, leftover/interrupted range math, and date formatting live in that widget file, while history reconstruction lives in `journaling_goal_history.dart` and row copy lives in `journaling_goal_view.dart`.

**Suggestion:** Move `_changePreview` and its helpers next to the view or history domain code, and keep the Goal page responsible for layout and form state. Add domain tests for preview strings, including a second change after the goal has already left its original setting.

**Why:** Preview rules are history rules. Keeping them in the screen makes the next period-change fix easy to apply in one place and miss in the other.

[CLN-002]

**Status:** complete

**Issue:** In `journaling_goal_view.dart`, `_interruptedRange` uses the same phone label in both branches:

```dart
    if (start.year == nowYear) {
      return '$startLabel – ${end.day}';
    }
    return '$startLabel – ${end.day}';
```

**Suggestion:** Return `'$startLabel – ${end.day}'` once. If a previous-year range should keep the year on the end date, format that end date with `_monthDay`.

**Why:** The duplicate branch hides whether previous-year interrupted rows were meant to differ from current-year rows.

[CLN-003]

**Status:** complete

**Issue:** Domain tests cover dropping today's change, including clearing `changes` when the original setting is restored. `FirestoreGoalRepository.saveJournalingGoalChange` deletes the `changes` field in that case, and `goal_repository_test.dart` never saves that restore.

**Suggestion:** Add a repository test: save a change, save the previous setting the same day, then expect `changes` to be absent and `ensureJournalingGoal` to restore an empty change list.

**Why:** `FieldValue.delete()` is the persistence path that returns a document to the pre-change shape. A failed delete would leave a one-item `changes` list, which restore rejects.

[CLN-004]

**Status:** complete

**Issue:** Several names in `journaling_goal.dart` describe the load-from-storage workflow. None of these functions reads Firestore or any other store. `JournalingGoalChange.restore` type-checks three given values and builds a change. `JournalingGoal.restore` validates given `count`, `period`, `startDate`, and optional `changes`, then builds a goal. `_changesFromStored` parses a change list and checks it against the current setting. `_periodFromStored` maps `"day"`, `"week"`, or `"month"` to a `JournalingPeriod`, or returns `null`. `_isStoredLocalDate` returns whether a string is a real `YYYY-MM-DD` day. In `lib/`, the only caller of `JournalingGoal.restore` is `GoalRepository._goalFromSnapshot`, after a document has already been read. Domain and widget tests call `JournalingGoal.restore` with literal values and never touch a store.

**Suggestion:** Name each function for the work it does on the values it receives. Keep storage reads in the repository.

| Current name | Suggested name |
| --- | --- |
| `JournalingGoalChange.restore` | `JournalingGoalChange.parse` |
| `JournalingGoal.restore` | `JournalingGoal.parse` |
| `_changesFromStored` | `_parseChanges` |
| `_periodFromStored` | `_tryParsePeriod` |
| `_isStoredLocalDate` | `_isCalendarDate` |

`parse` fits the factories and `_parseChanges` because those throw on bad input. `_tryParsePeriod` fits the helper that returns `null`.

**Why:** A name that describes the current caller hides the function's contract. These helpers accept values from a snapshot or from a test, and they succeed, return a miss, or throw based on those values alone.

[POS-001]

**Issue:** None.

**Suggestion:** The §6.5 daily-to-monthly and monthly-to-daily examples are reconstructed in domain tests, including overlapping November entries, the change marker, and the interrupted Nov 1–14 range. Weekly-to-monthly on Tuesday, December 1, 2026, keeps Nov 29–30 as interrupted.

**Why:** Those examples are the history check named on the issue, and the reconstructed current period is what the pill and dashboard now read.

[POS-002]

**Issue:** None.

**Suggestion:** `saveJournalingGoalChange` runs in a transaction, writes `count`, `period`, `startDate`, and `changes` together, and still restores documents that have no `changes` field. Signed-out saves throw and write nothing. The Goal page has no create, archive, or delete control.

**Why:** Existing journaling-goal documents keep working, and a save cannot land on another user's path.

[POS-003]

**Issue:** None.

**Suggestion:** Phone and desktop each have a change-form helper, the phone period control fills the card, and widget tests lock the mock-up preview strings, Reset, invalid counts, light/dark layouts, and the stacked desktop order.

**Why:** The issue asks for matching phone and desktop form, preview, and history, and the tests check those surfaces rather than only the domain engine.

[BLK-001]

**Status:** complete

**Issue:** After a larger-to-smaller change in the middle of the new period, the first new period is judged as a full period. `_judgedSpanPeriods` starts the calendar engine at the period start (or the original goal start), while entry eligibility starts on the change day. A monthly goal changed to 3 times per week on Wednesday, November 11, 2026, with entries on November 11 and 12, marks the week of November 8 as **Missed** once that week ends. A weekly goal that itself started on November 11 with the same entries marks that week **Partial**. Partial periods neither count toward nor break a streak; Missed periods break a streak.

**Suggestion:** When the new setting's period is smaller and the change day falls after that period's first day, start judgment at the change day so an unmet first period is Partial. Keep count-only changes judging the containing period against the new count. Cover the completed week of November 8 in `journaling_goal_history_test.dart`.

```dart
  final settingStart = _laterDate(goal.startDate, span.from);
  final engineStart = _engineStartDate(
    goalStartDate: settingStart,
    firstPeriodStart: firstPeriod.startDate,
  );
```

Use that later start only for a period-changing span. A count-only span still needs the containing period start so the current week or month is judged in full against the new count.

**Why:** Section 3.3 marks a first period Partial when tracking starts after the period's first day. Section 6.5 starts the new setting on the change day and counts only entries from that day. History currently records a miss for a short first week.

**Documentation:** [docs/REQUIREMENTS.md](docs/REQUIREMENTS.md) §3.3 and §6.5

[BLK-002]

**Status:** complete

**Issue:** Preview leftover and interrupted ranges clamp to `goal.startDate` and ignore the current setting's effective date. History reconstruction clamps to `span.from`. After monthly → weekly on November 11, a November 12 preview of weekly → daily says November 8–11 stays interrupted. Saving that change records November 11 only. A weekly setting that starts December 2 can likewise preview November 29–30 as an interrupted leftover when changing to monthly, while history omits that leftover.

**Suggestion:** Clamp preview range starts to the current setting's start: the last change's `effectiveDate`, or `startDate` when `changes` is empty. Reuse the same leftover/interrupted bounds as `journaling_goal_history.dart`.

```dart
  final settingStart = goal.changes.isEmpty
      ? goal.startDate
      : goal.changes.last.effectiveDate;
  final start = _laterDate(
    oldPeriod.startDate,
    _laterDate(goal.startDate, settingStart),
  );
```

**Why:** The issue requires a preview of how the change will take effect. A preview that names days the saved history will not keep as interrupted describes a different change.

[QST-001]

**Status:** complete

**Issue:** `journalingHistoryPageSize` is documented as the number of history periods on each page. `journalingHistorySlice` now pages the combined list, so a change marker occupies one of the 14 rows.

**Suggestion:** Confirm whether the first page should still show 14 periods, with markers extra, or 14 rows including markers. Update the constant comment and the paging tests to match.

**Why:** After a few changes, a page of daily history shows fewer judged days than before, and "Show older periods" appears earlier.
