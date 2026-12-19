# PLAN-76 — Show journaling progress in the Journal

Issue: [#76](https://github.com/kensodemann-projects/hypomnema/issues/76) (OPEN). Related to [#72](https://github.com/kensodemann-projects/hypomnema/issues/72). Change form / markers: [#77](https://github.com/kensodemann-projects/hypomnema/issues/77).

`JournalScreen` is entries-only: phone and desktop headers show Journal (desktop also Write), with no goal pill, no tabs, and no Journaling Goal body. `Shell` passes `goal`, `goalFailed`, and `clock` into `DashboardScreen` but constructs `JournalScreen` with only `repository` and `prompts`. Dashboard progress comes from `journalingPanelSummary` in `lib/app/dashboard_summary.dart` and `judgeCalendarPeriods` in `lib/features/goals/domain/calendar_period.dart` (streaks already computed there). Mock references: `docs/ui-mockups/phone/journaling-goal.html` and `docs/ui-mockups/desktop/journaling-goal.html`.

## Decisions

- Phone goal tab label is **Goal** (phone mock). Desktop label is **Journaling Goal**.
- History shows **14** periods first; **Show older periods** reveals **14** more each press (hide the control when none remain).
- Pill copy and met/unmet treatment match the mocks and the same counts/unit as the dashboard (`N of M` + unit from the current period; filled check when met, unchecked when not).
- Goal-page setting title uses the short mock form (**Once per day** / **N times per …**), not the dashboard’s **Journal once per …**.
- Latest mood is required on both form factors (issue AC), even though the phone mock’s three-stat row omits it—show it on the current-goal card.
- Journal must not import `lib/app/`; add pure view helpers under `lib/features/goals/domain/` that call `judgeCalendarPeriods` so pill progress stays aligned with the dashboard without relocating `dashboard_summary.dart` in this task.
- Tapping the pill selects the Journaling Goal tab. Hide the pill when `goal` is null or `goalFailed` (same gate as the dashboard panel).

## Out of scope

- Change form, preview, save/reset, change markers, interrupted-by-change history (#77).
- Mood Trend tab (feature 5).
- Creating, archiving, or deleting the journaling goal.

## Contract

- Pill: `"{entryCount} of {targetCount} {unit}"` (e.g. `1 of 1 today` / `0 of 1 today`).
- Tabs: phone **Entries** | **Goal**; desktop **Entries** | **Journaling Goal**; no Mood Trend.
- Streaks: `{n} day(s)|week(s)|month(s)` from `CalendarJudgment` current/longest under the goal’s period.
- History: newest first; under the **current** setting only; row primary/secondary/trailing follow the mock wording for met / missed / in progress / partial; paging 14 then +14.

## File order

| Order | Step       | Status | Files                   |
| ----- | ---------- | ------ | ----------------------- |
| 1     | [STEP-001] | complete | `lib/features/goals/domain/journaling_goal_view.dart`, then `test/features/goals/domain/journaling_goal_view_test.dart` |
| 2     | [STEP-002] | complete | `lib/features/journal/ui/journal_screen.dart`, then `lib/app/shell.dart`, then `test/features/journal/ui/journal_screen_test.dart`, then `test/app/shell_test.dart` |
| 3     | [STEP-003] | complete | `lib/features/journal/ui/journal_screen.dart` (goal tab body), then `test/features/journal/ui/journal_screen_test.dart` |

## Commit gate

```bash
make web
make check
```

Every commit-gate command must succeed with no warning or error before the agent commits that step. The Firebase CLI notice that another emulator suite is already running for project `kws-hypomnema` is allowed.

## [STEP-001] Add journaling goal view helpers

**Status:** complete

**Acceptance criteria:** Pure helpers expose pill label, short setting title, streak labels, latest mood, and newest-first history rows (with a 14/+14 visible slice) from goal + entry dates + now, matching the contracts above.

**Files**

1. `lib/features/goals/domain/journaling_goal_view.dart` — new presentation helpers on top of `judgeCalendarPeriods` / goal fields.
2. `test/features/goals/domain/journaling_goal_view_test.dart` — contract tests for pill, setting, streaks, history order, paging, and verdict labels.

**Change**

Implement view models/strings only (no widgets). Reuse the same current-period counts and unit wording the dashboard uses so pill progress matches. Do not add change markers or interrupted-by-change rows.

**Spot-check**

`flutter test test/features/goals/domain/journaling_goal_view_test.dart`

- Contract tests for pill, setting, streaks, history order, paging, and verdict labels pass.

**Done when:** Acceptance criteria hold, and the commit-gate commands succeed with no warning or error.

**Commit:** the agent commits after the commit-gate commands succeed with no warning or error.

## [STEP-002] Add Journal pill and tabs

**Status:** complete

**Acceptance criteria:** Journal headers show the goal pill with dashboard-aligned progress; tabs are Entries and Goal / Journaling Goal (no Mood Trend); pill selects the goal tab; Entries tab still lists entries as today; Shell passes `goal`, `goalFailed`, and `clock` into `JournalScreen`.

**Files**

1. `lib/features/journal/ui/journal_screen.dart` — accept goal/goalFailed/clock; `_phoneLayout` / `_desktopLayout` headers with pill; tab chrome; Entries body stays existing list/detail; empty goal tab placeholder OK until STEP-003.
2. `lib/app/shell.dart` — pass `goal`, `goalFailed`, `clock` into `JournalScreen`.
3. `test/features/journal/ui/journal_screen_test.dart` — pill, tabs, pill→goal tab, Entries unchanged; phone vs desktop labels.
4. `test/app/shell_test.dart` — Shell wiring if coverage requires it.

**Change**

Keep responsive shells balanced (`_phoneLayout` / `_desktopLayout`). Widgets from `package:material_ui/material_ui.dart`. Pill uses STEP-001 helpers. Hide pill when goal missing or failed.

**Spot-check**

`flutter test test/features/journal/ui/journal_screen_test.dart test/app/shell_test.dart`

- Pill, tabs, pill→goal tab, and Entries behavior hold on phone and desktop.

**Done when:** Acceptance criteria hold, and the commit-gate commands succeed with no warning or error.

**Commit:** the agent commits after the commit-gate commands succeed with no warning or error.

## [STEP-003] Build the Journaling Goal page

**Status:** complete

**Acceptance criteria:** Goal tab shows current setting and progress, current/longest streaks, latest mood, Today when an entry is dated today, and history newest first with Show older periods (+14); phone and desktop match the pill/tabs/current goal/history regions of `journaling-goal.html` (no change form).

**Files**

1. `lib/features/journal/ui/journal_screen.dart` — replace goal-tab placeholder with phone/desktop current-goal + history panes (symmetric helpers).
2. `test/features/journal/ui/journal_screen_test.dart` — current goal, streaks, mood, Today, history order, paging control.

**Change**

Drive UI from STEP-001 helpers and the same entry watch the Entries tab already uses. No change form, preview, or markers.

**Spot-check**

`flutter test test/features/journal/ui/journal_screen_test.dart`

- Current goal, streaks, mood, Today, history order, and paging control hold.

**Done when:** Acceptance criteria hold, and the commit-gate commands succeed with no warning or error.

**Commit:** the agent commits after the commit-gate commands succeed with no warning or error.
