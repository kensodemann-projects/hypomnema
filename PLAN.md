# PLAN-77 — Change the journaling goal's count and period

Issue: [#77](https://github.com/kensodemann-projects/hypomnema/issues/77) (OPEN). Related to [#72](https://github.com/kensodemann-projects/hypomnema/issues/72).

The Journaling Goal page in `lib/features/journal/ui/journal_screen.dart` shows the current setting, progress, streaks, latest mood, and history under that one setting. `journalingGoalView` in `lib/features/goals/domain/journaling_goal_view.dart` omits change markers and interrupted periods. `JournalingGoal` stores `count`, `period`, and `startDate` only. `GoalRepository` can create or restore the goal and cannot save a new count or period. The dashboard panel and the Journal pill judge the current period from `startDate` and the current setting, which is wrong after a larger-to-smaller change in the middle of a week or month.

**Decisions**

- Store setting history on `users/{uid}/goals/journaling`. Keep `count`, `period`, and `startDate` as the current setting and the original start. Add `changes`, a list of `{count, period, effectiveDate}` maps. A missing `changes` field means the current setting has applied since `startDate`. On the first save, write the previous setting with `effectiveDate` equal to `startDate`, then the new setting with today's local date. Later saves append. `startDate` stays the original creation day.
- A second save on the same local day replaces that day's change. History keeps one marker for that day, and the last saved setting judges today. If the replacement restores the setting that was in effect before today's change, drop today's change. If that leaves only the original setting, clear `changes`.
- Current streak and longest streak count only periods judged under the current setting, labeled in that setting's unit. An interrupted, partial, or in-progress period neither extends nor breaks a streak. Periods under an earlier setting do not enter those two numbers.
- After a smaller-to-larger change, entries in the new period count, including entries dated before the change and on or after `startDate`. After a larger-to-smaller change, only entries dated on or after the change day count toward the new setting. A count-only change judges the period that contains the change against the new count, including entries already in that period.
- Period size is day, then week, then month. A change of both count and period follows the period-direction rule, and the new period is judged against the new count.
- The form opens on the current count and period. Preview stays hidden, and Save change stays disabled, until the count is a whole number of at least 1 and the setting differs from the saved goal. Reset restores the saved count and period and hides the preview.
- Preview and history copy follow each form factor's `journaling-goal.html`. Phone and desktop keep their own sentences. Preview sentences for change kinds the mock-ups do not show follow that same pattern and the contract below.
- `journalingGoalView` and `journalingPanelSummary` both use the reconstructed current period, so the Goal page, the pill, and the dashboard stay on the same count after a change.
- The change form stays on `JournalScreen`. Saving goes through `GoalRepository`. `_SignedInShell` replaces its in-memory goal so Dashboard and Journal both refresh. A failed save shows `The journaling goal could not be saved.`
- History paging still uses `journalingHistoryPageSize` (14). Markers and interrupted rows count as list items in that page.
- Existing documents without `changes` restore as an unchanged goal. Create still writes `count`, `period`, and `startDate` only.

**Out of scope**

- Mood Trend, other goal types, Add Goal, and archive.
- Creating, archiving, or deleting the journaling goal.
- Changing `startDate`.
- Editing journal entries, except that existing recalculation from entry dates continues to apply.

**Contract**

History check, daily to monthly (§6.5): start once per day on Nov 1; journal every day Nov 1–15; change on Nov 15 to 20 times per month. November is in progress against 20, counting Nov 1–15. Marker: `Goal changed to 20 times per month on Nov 15`. Daily results for Nov 14, Nov 13, and earlier stay. Nov 1–14 entries appear in those daily rows and in the November total.

History check, monthly to daily (§6.5): start 20 times per month on Nov 1; 12 entries Nov 1–14; change on Nov 15 to once per day. Daily result for Nov 15 and later. Marker: `Goal changed to once per day on Nov 15`. Then interrupted `Nov 1–14` under 20 per month, 12 entries, neither met nor missed. October and earlier months stay under the monthly setting.

Weekly leftover (§6.5): weekly goal changed to monthly on Tuesday, Dec 1, 2026. The week began Sunday, Nov 29. Nov 29–30 is interrupted under the weekly setting. December starts Dec 1.

Marker: `Goal changed to {setting} on {Mon D}`, with `once per day` or `{n} times per {period}` lowercased at the start, matching `Goal changed to once per day on Nov 4`.

Interrupted row:

- Phone primary: `Nov 1 – 3` in the same month, `Nov 29 – Dec 1` across months, or a single day as `Nov 14`, then the old setting in the mock-up form `(3 per week)`.
- Desktop primary: `Nov 1 – Nov 3` in the same month, otherwise the same cross-month or single-day form, then `(3 per week)`.
- Phone secondary: `Interrupted by change`. Desktop secondary: `Interrupted by change · neither met nor missed`.
- Trailing: `1 entry` or `{n} entries`.
- Icon: `content_cut`, same treatment as a partial period.

A period judged under a setting that is no longer current appends that setting. Phone weekly rows use `(3/wk)`. Desktop rows, and phone interrupted rows, use `(3 per week)`. Previous daily and monthly rows use the same short or long form for that period. Current-setting rows keep today's titles (`Today, Nov 14`, `Week of Nov 8`, `November`) with no setting suffix.

Preview setting phrase: `once per day` or `{n} per {period}`. Preview starts with `Takes effect today.`

Locked mock-up preview, daily to 20 per month on Nov 14 with 12 entries since Nov 1:

- Phone: `Takes effect today. November will be judged against 20 per month, counting the 12 entries since Nov 1. Daily results through Nov 13 stay in history.`
- Desktop: `Takes effect today. November will be judged against 20 per month, and the 12 entries you've made since Nov 1 count toward it. Daily results through Nov 13 stay in your history.`

Other previews, phone (`your` omitted) and desktop (`your history`, and the desktop `you've made` clause on smaller-to-larger):

- Count only, day: `Today will be judged against {setting}. Earlier days stay in history.`
- Count only, week: `This week will be judged against {setting}. Earlier weeks stay in history.`
- Count only, month: `{Month} will be judged against {setting}. Earlier months stay in history.`
- Smaller to larger: `{New period} will be judged against {setting}, counting the {n} entries since {new period start}. {Old period} results through {yesterday} stay in history.` Use `1 entry` when the count is 1. `{New period}` is `November`, `the week of Nov 8`, or `December`. When a leftover prefix is interrupted, add `{range} stays as an interrupted {old period}.` before the old-results sentence.
- Larger to smaller: `{New current period} will be judged against {setting}, counting entries from {today}. {Interrupted range} stays in history as interrupted.`

`1 entries` is never used. Dates in preview and markers use the same `Nov 15` / `Nov 15, 2025` rule as current history titles.

**File order**

| Order | Step       | Status | Files                   |
| ----- | ---------- | ------ | ----------------------- |
| 1     | [STEP-001] | complete | `lib/features/goals/domain/journaling_goal.dart`, then `lib/features/goals/domain/journaling_goal_history.dart`, then `test/features/goals/domain/journaling_goal_test.dart`, then `test/features/goals/domain/journaling_goal_history_test.dart` |
| 2     | [STEP-002] | complete | `lib/features/goals/domain/journaling_goal_view.dart`, then `lib/app/dashboard_summary.dart`, then `lib/features/journal/ui/journal_screen.dart`, then `test/features/goals/domain/journaling_goal_view_test.dart`, then `test/app/dashboard_summary_test.dart`, then `test/features/journal/ui/journal_screen_test.dart` |
| 3     | [STEP-003] | complete | `lib/features/goals/data/goal_repository.dart`, then `test/helpers/fake_goal_repository.dart`, then `test/app/app_test.dart`, then `test/features/goals/data/goal_repository_test.dart` |
| 4     | [STEP-004] | complete | `lib/features/journal/ui/journal_screen.dart`, then `lib/app/shell.dart`, then `lib/app/app.dart`, then `test/helpers/fake_goal_repository.dart`, then `test/features/journal/ui/journal_screen_test.dart`, then `test/app/shell_test.dart`, then `test/app/app_test.dart`, then `test/app/dashboard_screen_test.dart` |

**Commit gate**

```bash
make web
make check
```

Every commit-gate command must succeed with no warning or error before the agent commits that step. The one allowed warning is the Firebase CLI notice that another emulator suite is already running for project `kws-hypomnema`. The rules tests start their own emulator on port 8180 while the dev suite stays on port 8080. That notice does not fail the gate.

## [STEP-001] Reconstruct history across setting changes

**Status:** complete

**Acceptance criteria:** `JournalingGoal` carries setting changes. Domain judgment applies §6.5, including the two worked examples, the weekly leftover, count-only changes, larger-to-smaller mid-week counting, and a same-day replacement. Existing restore call sites still compile. The Goal page still shows current-setting history only.

**Files**

1. `lib/features/goals/domain/journaling_goal.dart` — add `JournalingGoalChange` and a `changes` list. `create` uses an empty list. `restore` accepts optional `changes` and rejects an invalid change the same way it rejects an invalid goal. Add a method that applies a save for a local day, including the same-day replace and drop rules.
2. `lib/features/goals/domain/journaling_goal_history.dart` — judge every period from `startDate` through today under the setting that owned it. Mark interrupted ranges. Record a marker at each change. Count current-period entries with the eligibility rules in Decisions. Compute current and longest streaks from current-setting periods only.
3. `test/features/goals/domain/journaling_goal_test.dart` — restore with and without changes; apply a save; replace a same-day change; drop a same-day change that restores the previous setting.
4. `test/features/goals/domain/journaling_goal_history_test.dart` — the two §6.5 examples, weekly to monthly on Dec 1, 2026, count-only, monthly to weekly mid-week entry counting, streaks that ignore earlier settings, and an interrupted period that does not break a current-setting streak.

**Change**

Keep `judgeCalendarPeriods` as the single-setting engine. The new history function walks setting spans, calls that engine for each span, and stitches the results. A past span ends the day before the next change, except that a larger-to-smaller change closes the in-progress old period on that day as interrupted, and a smaller-to-larger change keeps only a leftover prefix as interrupted. A count-only change leaves completed old periods on the old count and gives the period that contains the change to the new count. Periods, markers, current count, and streaks are calculated from entries and `changes`, not stored.

**Spot-check**

```bash
flutter test test/features/goals/domain/journaling_goal_test.dart test/features/goals/domain/journaling_goal_history_test.dart
```

- The two §6.5 examples match the contract.
- A goal with no changes still judges as it does today.

**Done when:** acceptance criteria hold, and the commit-gate commands succeed with no warning or error.

**Commit:** the agent commits after the commit-gate commands succeed with no warning or error.

## [STEP-002] Show reconstructed progress, streaks, and history

**Status:** complete

**Acceptance criteria:** The Goal page, pill, and dashboard current count follow the reconstructed current period. History is newest first under the setting that judged each period, with a marker at each change and interrupted rows. Streak labels use the current setting. Phone and desktop history copy match the contract. The change form is still absent.

**Files**

1. `lib/features/goals/domain/journaling_goal_view.dart` — build the view from reconstructed history. Extend history rows so a marker can appear without a period verdict. Format interrupted rows, previous-setting suffixes, and markers. Keep paging on the combined list. Stop omitting change markers and interrupted periods.
2. `lib/app/dashboard_summary.dart` — take the current-period count from the same reconstruction.
3. `lib/features/journal/ui/journal_screen.dart` — render marker rows and interrupted rows. Choose phone or desktop history copy. Leave the change form out.
4. `test/features/goals/domain/journaling_goal_view_test.dart` — unchanged goals keep today's strings. Add the §6.5 histories, marker text, interrupted copy for phone and desktop, and current-setting streaks.
5. `test/app/dashboard_summary_test.dart` — after a larger-to-smaller mid-week change, the panel count ignores entries before the change day. After daily to monthly, November counts entries since Nov 1.
6. `test/features/journal/ui/journal_screen_test.dart` — a goal that already has changes shows the marker and interrupted row on phone and desktop. `Change goal` is still absent.

**Change**

`journalingGoalView` keeps its pill, setting title, mood, and Today fields. History rows gain a kind so the list can insert a marker. `_historyCard` draws a marker with the swap icon and the contract sentence, and draws an interrupted period with the contract primary, secondary, and trailing. `_resultIcon` already maps `interrupted` to `content_cut`. Pass the form factor into history formatting. Existing tests that open an unchanged daily or weekly goal keep their current titles.

**Spot-check**

```bash
flutter test test/features/goals/domain/journaling_goal_view_test.dart test/app/dashboard_summary_test.dart test/features/journal/ui/journal_screen_test.dart
```

- Unchanged-goal history titles stay the same.
- The §6.5 histories show the marker and, for monthly to daily, the interrupted row.

**Done when:** acceptance criteria hold, and the commit-gate commands succeed with no warning or error.

**Commit:** the agent commits after the commit-gate commands succeed with no warning or error.

## [STEP-003] Persist a new count and period

**Status:** complete

**Acceptance criteria:** Saving a valid new count, period, or both updates the stored current setting and `changes` under §6.5 and the same-day rules. Restore returns those changes. A document with no `changes` still restores. Signed-out save writes nothing. Create still writes the default goal without a `changes` field.

**Files**

1. `lib/features/goals/data/goal_repository.dart` — add `saveJournalingGoalChange` to `GoalRepository` and `FirestoreGoalRepository`. Read and write `changes`. Reject a count below 1. Keep `ensureJournalingGoal` behavior for create and restore.
2. `test/helpers/fake_goal_repository.dart` — implement the new method and remember the saved goal.
3. `test/app/app_test.dart` — `ThrowingGoalRepository` implements the new method.
4. `test/features/goals/data/goal_repository_test.dart` — first save writes the initial span and the new setting; a later day appends; a same-day save replaces; restore without `changes` still works; signed-out save throws `GoalRepositoryException` and writes nothing; invalid stored `changes` throws `InvalidJournalingGoalException` and leaves the document in place.

**Change**

Save runs in a transaction on the existing journaling document. It updates `count` and `period`, leaves `startDate` unchanged, and writes `changes` as decided. Restore maps each stored change through the same count, period, and date checks as the current setting. `ensureJournalingGoal` still creates `{count, period, startDate}` when the document is missing.

**Spot-check**

```bash
flutter test test/features/goals/data/goal_repository_test.dart test/app/app_test.dart
```

- A stored goal without `changes` still ensures.
- The first save stores both the previous setting and the new one.

**Done when:** acceptance criteria hold, and the commit-gate commands succeed with no warning or error.

**Commit:** the agent commits after the commit-gate commands succeed with no warning or error.

## [STEP-004] Add the change form, preview, and save

**Status:** complete

**Acceptance criteria:** The Goal page shows the change form from `journaling-goal.html` on phone and desktop, in light and dark themes. The count is a whole number of at least 1. The period is day, week, or month. A valid different setting shows the preview. Reset restores the form. Save updates the goal, history, pill, and dashboard. The page has no control that creates, archives, or deletes this goal.

**Files**

1. `lib/features/journal/ui/journal_screen.dart` — add `_phoneChangeGoal` and `_desktopChangeGoal`. Place the form between current progress and history on phone, and under the current-goal card on desktop, including the stacked desktop layout. Wire Times, Day/Week/Month, preview, Reset, and Save change. Keep `Scaffold` and the breakpoint in `build`.
2. `lib/app/shell.dart` — pass `GoalRepository` and an `onGoalChanged` callback into `JournalScreen`.
3. `lib/app/app.dart` — pass the repository into `Shell`. On save, replace `_goal` so Dashboard and Journal rebuild.
4. `test/helpers/fake_goal_repository.dart` — support a save failure for the snackbar test.
5. `test/features/journal/ui/journal_screen_test.dart` — replace `Change goal` finds-nothing checks. Cover form defaults, invalid count, preview for the mock-up daily-to-monthly case, reset, save, same-day replace, phone and desktop copy, light and dark, and the absence of create, archive, and delete.
6. `test/app/shell_test.dart` — after a save, the Journal pill uses the new setting.
7. `test/app/app_test.dart` — pass the repository through sign-in if the shell constructor changes.
8. `test/app/dashboard_screen_test.dart` — after a save, the dashboard panel uses the new setting and current-period count.

**Change**

The form uses widgets from `package:material_ui/material_ui.dart`. Preview copy comes from the contract. Save calls `saveJournalingGoalChange` with the clock's local day, then `onGoalChanged`. Failure leaves the previous goal on screen and shows `The journaling goal could not be saved.` Helpers stay `_phoneLayout` / `_desktopLayout`, then `_phoneGoalPane` / `_desktopGoalPane`, then `_phoneCurrentGoal` / `_desktopCurrentGoal` and `_phoneChangeGoal` / `_desktopChangeGoal`. The page still has Show older periods. Tests derive widths from `kDesktopLayoutMinWidth`.

**Spot-check**

```bash
flutter test test/features/journal/ui/journal_screen_test.dart test/app/shell_test.dart test/app/dashboard_screen_test.dart
```

- The mock-up preview appears before save.
- After save, history shows the new marker and the dashboard panel matches the new setting.

**Done when:** acceptance criteria hold, and the commit-gate commands succeed with no warning or error.

**Commit:** the agent commits after the commit-gate commands succeed with no warning or error.
