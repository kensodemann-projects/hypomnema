# PLAN-99 — Desktop Journal tab bar is centered and sized to its labels

Issue: [#99](https://github.com/kensodemann-projects/hypomnema/issues/99) (OPEN).

On desktop, `_desktopTabs` in `lib/features/journal/ui/journal_screen.dart` builds the Journal tab bar through `_tabBar` with `scrollable: true`. That path wraps a `Row` whose `mainAxisSize` is `MainAxisSize.min` in a horizontal `SingleChildScrollView`. `_desktopLayout` places that bar in a `Column` with the default `CrossAxisAlignment.center`, so the bar shrinks to the three labels and sits in the center of the Journal content area. The phone bar from `_phoneTabs` uses a full-width `Row` and stays correct. Desktop mock-ups use `.tabs` in `docs/ui-mockups/desktop/shared.css`: a full-width flex row with `padding: 0 20px` and a bottom border. Widget coverage is in `test/features/journal/ui/journal_screen_test.dart`.

**Out of scope**

- Phone Journal tab bar width, labels, and layout.
- Desktop tab labels, icons, selected underline, and tab switching.
- Journal header, page content, and shell navigation.
- A separate overflow treatment for desktop tabs. A narrow window already uses the phone layout.

**Contract**

- Desktop tab labels stay `Entries`, `Mood Trend`, and `Journaling Goal`.
- Phone tab labels stay `Entries`, `Mood`, and `Goal`.
- Desktop tab bar padding stays `EdgeInsets.symmetric(horizontal: 20)`.

## File order

| Order | Step       | Status | Files                                                                                          |
| ----- | ---------- | ------ | ---------------------------------------------------------------------------------------------- |
| 1     | [STEP-001] |        | `test/features/journal/ui/journal_screen_test.dart`, then `lib/features/journal/ui/journal_screen.dart` |

## Commit gate

```bash
make web
make check
```

Every commit-gate command must succeed with no warning or error before the agent commits that step, except the Firebase CLI notice that another emulator suite is already running for project `kws-hypomnema`.

## [STEP-001] Stretch the desktop Journal tab bar

**Status:**

**Acceptance criteria:** On a desktop-width Journal, the tab bar spans the full width of the Journal content area, the three tabs are left-justified, and the bar’s bottom edge spans that full width. That holds when Entries, Mood Trend, or Journaling Goal is selected, in the light theme and the dark theme. Desktop labels, icons, selected underline, and tab switching stay as they are. The phone Journal tab bar stays as it is.

**Files**

1. `test/features/journal/ui/journal_screen_test.dart` — assert the desktop tab bar is full width and left-justified on Entries, Mood Trend, and Journaling Goal, in light and dark themes. Keep the existing phone and desktop tab label and switching assertions.
2. `lib/features/journal/ui/journal_screen.dart` — make the desktop tab bar fill the Journal content width and left-align the tabs.

**Change**

In `_desktopTabs`, stop passing `scrollable: true`. Leave the three desktop tabs, their keys, labels, icons, and the `EdgeInsets.symmetric(horizontal: 20)` padding as they are. With `scrollable` false, `_tabBar` uses a `MainAxisSize.max` `Row`, so the bar fills the Journal content width, the tabs sit on the left, and the bottom border spans that width.

After that change, nothing in `journal_screen.dart` passes `scrollable: true`. Remove the unused `scrollable` parameter and the horizontal `SingleChildScrollView` branch from `_tabBar`. Leave `_phoneTabs` unchanged.

In the Journal screen tests, pump the existing desktop size. Find the tab bar as the `DecoratedBox` that draws the bottom border around `journal-tab-entries`, `journal-tab-mood`, and `journal-tab-goal`. Assert that the bar’s width equals the Journal screen width, that `journal-tab-entries` starts 20 pixels from the bar’s left edge, and that the bar’s bottom edge spans the bar. Repeat with Entries selected, after selecting Mood Trend, and after selecting Journaling Goal. Repeat in `AppTheme.light` and `AppTheme.dark`. Keep asserting the desktop labels, icons, and selected underline. On the existing phone size, keep asserting that the phone tabs still show `Entries`, `Mood`, and `Goal` and still share the bar equally.

**Spot-check**

```bash
flutter test test/features/journal/ui/journal_screen_test.dart
```

- The new desktop tab-bar width and alignment assertions pass on Entries, Mood Trend, and Journaling Goal, in light and dark themes.
- Existing Journal tab label, selection, and switching tests still pass on phone and desktop.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase CLI notice named above.

**Commit:** the agent commits after the commit-gate commands succeed with no warning or error.
