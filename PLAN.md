# PLAN-75 — Show the journaling goal on the dashboard

Issue: [#75](https://github.com/kensodemann-projects/hypomnema/issues/75) (OPEN).

Related to [#72](https://github.com/kensodemann-projects/hypomnema/issues/72).

`_ShellState._destinations` still builds Dashboard as `_ShellContent(label: 'Dashboard')`, a centered label, in `lib/app/shell.dart`. `_SignedInShell._ensureJournalingGoal` in `lib/app/app.dart` calls `GoalRepository.ensureJournalingGoal` once and drops the `JournalingGoal`. `JournalScreen._openEditor` in `lib/features/journal/ui/journal_screen.dart` is what presents `JournalEditor`: a dialog on desktop and a full-screen route on the phone. `judgeCalendarPeriods` in `lib/features/goals/domain/calendar_period.dart` already counts entries in the current day, week, or month. `AppColors` has warning and info, and no success color for the Today chip or a met progress fill.

## Decisions

- The dashboard summary and screen live in `lib/app/`. The panel composes the journaling goal and the journal, and that composition belongs with the shell.
- The dashboard uses the `JournalingGoal` from the existing `ensureJournalingGoal` call. It does not call ensure again, so sign-in still ensures the goal once.
- Phone and desktop share one text role for each kind of text, and each role keeps its Material size, weight, height, and letter spacing. The title is `titleLarge`, the date line is `bodySmall`, the "Journaling" label is `labelMedium`, the setting name is `titleMedium`, the count is `headlineMedium`, the period unit is `bodyMedium`, the meta line is `bodySmall`, and "Today" is `labelMedium`. The mood digit stays the existing `MoodSwatch` at `MoodSwatchSize.regular`.
- The latest mood is the entry with the latest `createdAt`, which is the order `JournalEntryRepository.watch` already uses. An equal `createdAt` uses the later `localDateTime`. Today means an entry whose local calendar date is today.
- A count of 1 reads "Journal once per day", "Journal once per week", or "Journal once per month". Any other count reads "Journal 4 times per week" and the same shape for day and month. The unit beside the count is "today", "this week", or "this month".
- The Today chip and a met progress fill use success colors from the dashboard mock-ups, added to `AppColors`.

## Out of scope

- The Add Goal button and the "No goals yet" panel.
- Any goal panel other than journaling.
- Changing the journaling goal, and the Journaling Goal page.
- Archive.

## Contract

Saturday, November 14, 2026 is the sample day. Its calendar week is Sunday, November 8 through Saturday, November 14.

- Phone header: `Sat, Nov 14 · Week of Nov 8–14`
- Desktop header: `Saturday, November 14 · Week of Nov 8–14`
- The separator is space, middle dot (`·`), space. The week range uses an en dash (`–`).
- A week inside one month: `Week of Nov 8–14`. A week across months in one year: `Week of Nov 29–Dec 5` (Sunday, November 29, 2026). A week across years: `Week of Dec 27, 2026–Jan 2, 2027` (Sunday, December 27, 2026). The date itself never includes a year.
- Setting and progress for the default goal with no entries: `Journaling`, `Journal once per day`, `0 of 1`, `today`, and `No entries yet`. No Today chip and no mood.
- The same goal with one entry dated today and mood 4: `1 of 1`, `today`, a Today chip reading `Today`, and mood 4. Phone places the swatch at the end of the progress row. Desktop places `Latest mood` and the swatch on the meta line, and does not also say `No entries yet`.
- A weekly goal of 4 with three entries in the current week, none dated today: `Journal 4 times per week`, `3 of 4`, `this week`, the latest mood, and no Today chip.
- A monthly goal of 20: `Journal 20 times per month` and `this month`.
- The count shows the real entry total when it passes the target, such as `5 of 1`. The bar fills completely and uses the success color once the count is met. Below the target the fill is `colorScheme.primary` and its width is `entryCount / count`.
- Entries dated before the goal's `startDate` do not add to the period count. `judgeCalendarPeriods` already skips them. They still supply a latest mood, and an entry dated today still shows Today.
- When today is before `startDate`, the period count is 0, the bar is empty, and the setting and unit still show.
- Write reads `Write` and uses `Icons.edit`. The type icon is `Icons.edit_note`. The Today icon is `Icons.check_circle`.
- Absent copy: `Add Goal` and `No goals yet`.
- Goal load failure: `The journaling goal could not be loaded.`
- Entry load failure: `The entries could not be loaded.`

## File order

| Order | Step       | Status | Files |
| ----- | ---------- | ------ | ----- |
| 1     | [STEP-001] | complete | `lib/app/dashboard_summary.dart`, then `test/app/dashboard_summary_test.dart` |
| 2     | [STEP-002] | complete | `lib/core/theme/app_theme.dart`, then `test/core/theme/app_theme_test.dart`, then `lib/features/journal/ui/journal_editor.dart`, then `lib/features/journal/ui/journal_screen.dart`, then `lib/app/dashboard_screen.dart`, then `test/app/dashboard_screen_test.dart` |
| 3     | [STEP-003] | complete | `lib/app/app.dart`, then `lib/app/shell.dart`, then `test/app/shell_test.dart` |

## Commit gate

The human commits. A spot-check does not replace the gate.

```bash
make web
make check
```

Every commit-gate command must succeed with no warning or error before that commit. The one notice that does not fail the gate is the Firebase CLI notice that another emulator suite is already running for project `kws-hypomnema`. The rules tests start their own emulator on port 8180 while the dev suite stays on port 8080.

## [STEP-001] Describe the dashboard header and journaling panel

**Status:** complete

**Acceptance criteria:** A fixed local date produces the phone and desktop header lines, and a journaling goal plus entries produces the setting, the current-period count, the unit, whether the goal is met, whether an entry is dated today, and the latest mood.

**Files**

1. `lib/app/dashboard_summary.dart` — pure summary of the header and the journaling panel.
2. `test/app/dashboard_summary_test.dart` — asserts the contract strings and the progress rules.

**Change**

Add a `DashboardEntry` with the stored `localDateTime`, `createdAt`, and `mood`. Add `dashboardHeader({required DateTime now})` returning the phone and desktop lines in the contract. The week is always the Sunday-through-Saturday week that contains `now`, from `calendarPeriodContaining` with `JournalingPeriod.week`, even when the goal's period is a day or a month. Spell weekdays and months the same way `lib/features/journal/domain/journal_list.dart` already does (`Sat`, `Saturday`, `Nov`, `November`). Leave those private lists where they are.

Add `journalingPanelSummary` taking a `JournalingGoal`, `now`, and the entries. Derive the setting and unit from `goal.count` and `goal.period` using the contract phrasing. Take the current period's `entryCount` from `judgeCalendarPeriods`, passing each entry's calendar date from `calendarDateFromDateTime`. `met` is `entryCount >= goal.count`. When that judgment has no periods, the count is 0 and `met` is false. `loggedToday` is true when any entry's calendar date is today's local date. `latestMood` is null when there are no entries; otherwise it is the mood chosen by the `createdAt` rule in Decisions.

**Spot-check**

`flutter test test/app/dashboard_summary_test.dart`

- The November 14, 2026 headers, the cross-month week, and the cross-year week match the contract.
- Once per day, four times per week, and twenty times per month match the contract, including an over-target count, entries before `startDate`, a day before `startDate`, and the latest-mood tie.

**Done when:** The acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase emulator notice named in Commit gate.

**Commit:** the commit-gate commands succeed with no warning or error, except the Firebase emulator notice named in Commit gate.

## [STEP-002] Draw the journaling panel

**Status:** complete

**Acceptance criteria:** The phone and desktop dashboards show one journaling panel with the primary-container-to-surface wash, the summary from [STEP-001], the Today chip only when `loggedToday` is set, and Write opening a new journal editor. The panel is the only goal panel. Light and dark themes both use that theme's colors.

**Files**

1. `lib/core/theme/app_theme.dart` — success colors on `AppColors`.
2. `test/core/theme/app_theme_test.dart` — the light and dark contracts include those colors.
3. `lib/features/journal/ui/journal_editor.dart` — one function presents a new or existing editor.
4. `lib/features/journal/ui/journal_screen.dart` — `_openEditor` uses that function.
5. `lib/app/dashboard_screen.dart` — the dashboard header and journaling panel.
6. `test/app/dashboard_screen_test.dart` — phone, desktop, light, dark, empty, logged today, and Write.

**Change**

Add `success` and `successContainer` to `AppColors`, including equality, `hashCode`, `copyWith`, and `lerp`. Light is `0xFF1A6B3A` and `0xFFC3EFCF`. Dark is `0xFF8BD8A0` and `0xFF0D5229`. Extend both palettes in the theme test.

Add `openJournalEditor` next to `JournalEditor`. It takes the `BuildContext`, the `desktop` flag, `onSubmit`, `loadPrompts`, and an optional `JournalEntry`. On desktop it shows the editor in `showDialog` with `barrierColor` set to `colorScheme.scrim`. On the phone it pushes the editor with `MaterialPageRoute`. `JournalScreen._openEditor` keeps its save-versus-update closure and calls this function, so the journal editor still opens the same way.

Add `DashboardScreen` with the goal (`JournalingGoal?`), `goalFailed`, the journal repository, the prompt repository, `onOpenJournal`, and a `clock` that defaults to `DateTime.now`. Build `_phoneLayout` and `_desktopLayout`, then the shared panel. Do not wrap another `Scaffold`; the shell already has one.

The header title is `Dashboard`. The date line is the phone or desktop string from `dashboardHeader`. The phone header uses `AppMetrics.barHeight` as its minimum height, surface color, and left padding of 16. The desktop header uses `AppMetrics.headerHeight` as its minimum height, padding `fromLTRB(28, 18, 28, 14)`, surface color, and a bottom border of `outlineVariant` at `AppMetrics.borderWidth`. There is no Add Goal action in either header.

The body holds one panel. Phone padding is `fromLTRB(16, 8, 16, 24)` and the panel is full width, with padding `fromLTRB(16, 14, 16, 14)` and a gap of 8. Desktop padding is `fromLTRB(28, 24, 28, 40)`. The desktop panel width is one column of a grid whose minimum column is 300 and whose gap is 16: column count is the greatest count that fits, at least one, and the panel is the width of the first column, aligned to the start. The desktop panel padding is `fromLTRB(18, 16, 18, 16)`, the gap is 10, and the minimum height is 196.

The panel background is a 160° wash, using CSS degrees where 0° points up and angles grow clockwise. It starts at `colorScheme.primaryContainer` and reaches `colorScheme.surface` at 70 percent of the line; the rest is surface. The border is `outlineVariant` at `borderWidth`, and the radius is `cardRadius`. Tapping the panel calls `onOpenJournal`. The Write button is a `FilledButton.icon` and does not call `onOpenJournal`. Write calls `openJournalEditor` for a new entry, with `desktopLayoutFor`, `repository.save`, and `prompts.load`.

While the goal is null and `goalFailed` is false, or while the entry watch has not emitted, show a centered `CircularProgressIndicator`. When `goalFailed` is true, show no panel and one floating snackbar with the goal-failure sentence. When the entry watch errors, show no panel and one floating snackbar with the entry-failure sentence. A later successful entry snapshot clears that failure.

Use the text roles in Decisions, colored with `onSurface` for the title, setting, and count, and `onSurfaceVariant` for the date, type label, unit, and meta. The Today chip uses `successContainer` behind `success` and is not a button. The progress track is 8 tall, radius 4, on `surfaceContainerHigh`. The fill uses `success` when `met` is true and `primary` otherwise, with width clamped to the track.

Keys: `dashboard-title`, `dashboard-date`, `dashboard-loading`, `journaling-panel`, `journaling-write`, `journaling-today`, `journaling-progress`, `journaling-mood`.

**Spot-check**

`flutter test test/app/dashboard_screen_test.dart test/core/theme/app_theme_test.dart test/features/journal/ui/journal_screen_test.dart`

- Phone and desktop, in light and dark, show the empty panel and the logged-today panel from the contract, and the dark wash uses the dark primary container and surface.
- Write opens the editor and leaves `onOpenJournal` uncalled. Tapping the rest of the panel calls `onOpenJournal` and does not open the editor.
- `Add Goal` and `No goals yet` are absent. The journal screen still opens its editor for a new entry and for edit.

**Done when:** The acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase emulator notice named in Commit gate.

**Commit:** the commit-gate commands succeed with no warning or error, except the Firebase emulator notice named in Commit gate.

## [STEP-003] Replace the dashboard placeholder

**Status:** complete

**Acceptance criteria:** The signed-in Dashboard destination shows the journaling panel from [STEP-002]. Write opens the editor and stays on Dashboard. Selecting the panel opens Journal. Archive still shows its placeholder. Sign-in still ensures the journaling goal once, and a failed ensure still leaves the shell up.

**Files**

1. `lib/app/app.dart` — keep the ensured goal and pass it to the shell.
2. `lib/app/shell.dart` — Dashboard builds `DashboardScreen` instead of `_ShellContent`.
3. `test/app/shell_test.dart` — the dashboard destination shows the panel, and the panel opens Journal.

**Change**

`_SignedInShell` stores the `JournalingGoal` from `ensureJournalingGoal` and a failure flag. On success, `setState` with that goal. On failure, `setState` with the failure flag and no goal. Ignore the result when the state is already unmounted. Pass the goal, the failure flag, and a clock into `Shell`. The clock defaults to `DateTime.now`.

`Shell` passes those, plus `journalEntries`, `prompts`, and an `onOpenJournal` callback, into `DashboardScreen`. `onOpenJournal` selects the Journal destination by its label. Archive still uses `_ShellContent`.

`pumpShell` takes the goal and clock and passes a ready goal, so existing `pumpAndSettle` calls are not left on the loading indicator. Use Saturday, November 14, 2026 as that clock. Tests that currently expect the `shell-content` label `Dashboard` instead expect the journaling panel and `Journal once per day`. Archive expectations stay on `shell-content`. Add coverage that tapping the panel selects Journal and leaves the editor closed, and that Write opens the editor while Dashboard stays selected. `test/app/app_test.dart` already expects `ensureCalls` to be 1 and expects the phone shell when ensure throws; keep those outcomes.

**Spot-check**

`flutter test test/app/shell_test.dart test/app/app_test.dart`

- Phone and desktop open on the journaling panel, with no `Add Goal` and no `No goals yet`.
- Tapping the panel selects Journal. Write opens the editor and Dashboard stays selected.
- Ensure still runs once, and a thrown ensure still shows the phone shell.

**Done when:** The acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase emulator notice named in Commit gate.

**Commit:** the commit-gate commands succeed with no warning or error, except the Firebase emulator notice named in Commit gate.
