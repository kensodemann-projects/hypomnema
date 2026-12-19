# Review of pull request 88

## Summary

Reviewed the `main` diff for [#88](https://github.com/kensodemann-projects/hypomnema/pull/88) (Journal goal pill, Entries and Goal tabs, Journaling Goal page, view helpers, Shell wiring, and tests). Request changes. The pill, tab labels, newest-first history, and 14-period paging match issue 76 for the daily default, and the view helpers keep Journal off `lib/app/`. Two behaviors should be fixed before merge: the phone current-goal card labels weekly and monthly progress as **Today**, and a failed goal leaves the Goal tab blank with no message. Layout constants, text roles, helper order, and tab semantics also miss the repo’s UI rules.

## Finding counts

| Category                                   | Count |
| ------------------------------------------ | ----: |
| 🔒 Security concerns (immediate attention) |     0 |
| ⚡ Performance issues/optimizations        |     0 |
| 🧹 Code cleanup and maintainability        |     5 |
| 📚 Documentation gaps                      |     0 |
| ✅ Positive feedback                       |     2 |
| 🚨 Critical blockers                       |     2 |
| 💭 Questions for discussion                |     0 |
| **Total**                                  |     9 |

## Findings

### 🧹 Code cleanup and maintainability

[CLN-001]

**Status:** complete

**Issue:** The current setting title uses a different `textTheme` role on each form factor. Phone `_phoneCurrentGoal` paints `view.settingTitle` with `titleLarge`. Desktop `_desktopCurrentGoal` paints the same string with `headlineSmall`. The phone progress count is a `titleLarge` stat value; the desktop count is `headlineMedium`.

**Suggestion:** Pick one role per kind of text and use it on both form factors, without changing size, weight, height, or letter spacing.

```dart
Text(view.settingTitle, style: theme.textTheme.titleLarge)
```

If the mock’s larger desktop title must stay, still use that same role on phone rather than a second role for the same title.

**Why:** The workspace text-role rule requires the same role on phone and desktop for the same kind of text. The mocks differ in size; the rule still asks for one role.

[CLN-002]

**Status:** complete

**Issue:** The desktop goal page introduces two layout numbers in `journal_screen.dart`: `_desktopGoalTwoColumnMinWidth = 720.0` and `maxWidth: 1180`. Application code is supposed to take cross-screen layout numbers from `lib/core/constants/` and not scatter literal breakpoints.

**Suggestion:** Move the two-column minimum and the 1180 content cap into `lib/core/constants/layout.dart` (or another product constant file there) and read those names from the goal pane. Keep test widths as expressions on existing constants such as `kDesktopLayoutMinWidth`.

**Why:** `720` decides a layout branch the same way `kDesktopLayoutMinWidth` does. Leaving it in the screen makes the next desktop width change a hunt through widget files. `1180` is the desktop mock’s `.goal-layout` max width and belongs with the other product layout numbers.

[CLN-003]

**Status:** complete

**Issue:** Private helpers are not ordered shells, then dispatch, then panes. After `_phoneLayout` and `_desktopLayout` the file builds headers and tabs, and `_journalBody` (the dispatch between Entries and the goal page) sits in the middle of the pane builders. `_entriesBody` is still further down, after the goal widgets.

**Suggestion:** Keep the two shells first. Put `_journalBody` immediately after them. Then list header, tab, goal, and entries pane helpers. Both form factors already have symmetric pairs (`_phoneHeader` / `_desktopHeader`, `_phoneGoalPane` / `_desktopGoalPane`); keep that pairing.

**Why:** The workspace rule puts one layer of decision in one place and asks for that top-down order so a reader can find the shell, the tab switch, and the pane without scanning the whole 1,400-line screen.

[CLN-004]

**Status:** complete

**Issue:** Journal tabs are an `InkWell` with a selected underline and no `Semantics`. Journal list rows in the same feature already expose `button: true` and `selected`. Screen readers hear the tab label and can tap it, but they are not told which tab is selected.

**Suggestion:** Wrap `_journalTab` the way `JournalEntryList` wraps a row:

```dart
return Semantics(
  button: true,
  selected: selected,
  child: InkWell(
    key: tabKey,
    onTap: onTap,
    ...
  ),
);
```

Add a widget test that the Goal tab reports selected after a pill tap, on phone and desktop.

**Why:** Entries versus Goal is now the Journal’s primary switch. Selected state is the information that switch has to announce. WAI-ARIA tabs use the same selected flag.

**Documentation:** https://www.w3.org/WAI/ARIA/apg/

[CLN-005]

**Status:** complete

**Issue:** Widget coverage for the new Journal UI stays on the light daily path. New goal-page tests pump `AppTheme.light` only, while older journal cases loop light and dark. The Goal tab is never opened for a weekly or monthly goal, so the phone **Today** label in [BLK-001] is untested. `goalFailed: true` only asserts that the pill is hidden. Opening the Goal tab with a failed goal, or with `goal` still null, is untested. Desktop history paging is untested. The desktop journal tests use `kDesktopLayoutMinWidth + 400`, which never exercises the stacked desktop goal layout under 720.

**Suggestion:** Add cases that:

- Open the Goal tab for a weekly goal and expect the period unit, not **Today**, on the phone card.
- Loop the pill, tabs, and goal page through `AppTheme.light` and `AppTheme.dark`.
- Open the Goal tab with `goalFailed: true` and expect the same failure treatment as Dashboard, not an empty body.
- Pump a desktop width just above `kDesktopLayoutMinWidth` and assert the stacked goal layout, plus one width wide enough for two columns.

**Why:** Issue 76 asks for phone and desktop in light and dark. The current tests lock the daily happy path and would still pass if weekly progress were mislabeled or a failed goal painted a blank tab.

### ✅ Positive feedback

[POS-001]

**Issue:** Pill and page copy live in `journalingGoalView` on top of `judgeCalendarPeriods`, so Journal does not import `lib/app/` and the pill still uses the dashboard’s current-period count and unit.

**Suggestion:** Keep that split. The helper tests cover empty daily progress, a met day, a weekly 3 of 4, monthly copy, over-target counts, entries before `startDate`, latest-mood ties, newest-first history, partial weeks and months, year rollover, and 14 / +14 paging. Shell now passes `goal`, `goalFailed`, and `clock` into `JournalScreen`, and the shell tests check the pill on phone and desktop.

**Why:** One judgment path keeps `1 of 1 today` and `3 of 4 this week` aligned with Dashboard without moving `dashboard_summary.dart` in this task.

[POS-002]

**Issue:** The Journal chrome matches the issue’s tab contract and leaves later work out. Phone tabs are Entries and Goal. Desktop tabs are Entries and Journaling Goal. Mood and Mood Trend are absent. Tapping the pill selects the goal tab. The Change goal form and change markers are not on the page. History is newest first under the current setting, and Show older periods hides when no rows remain.

**Suggestion:** Keep the out-of-scope omissions. The goal-page tests already assert that Change goal is missing, and the paging test walks 29 daily periods through two extra pages until the control disappears.

**Why:** Issue 76 is the pill, tabs, current goal, and history. Issue 77 still owns the change form and markers. Feature 5 still owns Mood Trend.

### 🚨 Critical blockers

[BLK-001]

**Status:** complete

**Issue:** The phone current-goal card always labels the first stat **Today**, including when the goal is weekly or monthly. `_phoneCurrentGoal` uses `_todayLabel` beside `'${view.entryCount} of ${view.targetCount}'`. A weekly goal whose pill correctly reads `3 of 4 this week` then shows **Today** / `3 of 4` on the Goal tab. Desktop uses `view.unit` (`today`, `this week`, `this month`) next to the same count, matching Dashboard.

**Suggestion:** Drive the phone stat from the same unit the pill already uses, or from a period-specific label that is not the word Today unless the period is a day.

```dart
_stat(
  context,
  label: view.unit,
  value: '${view.entryCount} of ${view.targetCount}',
)
```

Cover it with a phone Goal-tab test for `JournalingGoal.restore(count: 4, period: 'week', ...)`.

**Why:** Issue 76 requires the current setting and progress on that page. The phone mock’s **Today** label is the daily case. A weekly or monthly count under **Today** is the wrong period.

[BLK-002]

**Status:** complete

**Issue:** When `goalFailed` is true, the Goal tab body is `SizedBox.shrink()` and Journal never reports the failure. Dashboard shrinks its panel and shows the snackbar `The journaling goal could not be loaded.` Journal hides the pill, which is right, but the Goal tab stays on screen. Opening it paints an empty page. While `goal` is still null and `goalFailed` is false, that tab shows a spinner, so a permanent failure is the path that goes blank.

**Suggestion:** Follow Dashboard: report the goal failure once, and keep the Goal tab from looking like a successful empty history.

```dart
if (widget.goalFailed) {
  _reportGoalError();
}
```

Use the same snackbar copy as Dashboard, and add a journal test that `goalFailed: true` still shows that message after the Goal tab is opened.

**Why:** The new tab is part of Journal. A signed-in user who lands on Journal after ensure fails can open Goal and see nothing, with no explanation. The pill tests only check that the header control is gone.
