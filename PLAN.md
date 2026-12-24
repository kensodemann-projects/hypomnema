# PLAN-91 — Use available desktop width on Journal Detail and Journaling Goal

Issue: [#91](https://github.com/kensodemann-projects/hypomnema/issues/91) (OPEN).

On desktop Journal Detail, `JournalEntryDetail._widthBox` in `lib/features/journal/ui/journal_entry_detail.dart` caps the entry card, private-entry cover, and reveal banner at 760px and centers them. The header with the mood badge, subject, Edit, and Make Private / Make Public already stretches across the padded detail pane in `_desktopDetailPane` in `lib/features/journal/ui/journal_screen.dart`. On desktop Journaling Goal, once `desktopGoalTwoColumnForWidth` is true, `_goalPane` wraps the two-column row in `Align` and `ConstrainedBox` with `kDesktopGoalMaxWidth` (1180) from `lib/core/constants/layout.dart`, so the left column shifts inward and History stops growing. Desktop mock-ups repeat those caps in `docs/ui-mockups/desktop/journal.css` (`.entry-detail`) and `docs/ui-mockups/desktop/journaling-goal.html` (`.goal-layout`). `test/features/journal/ui/journal_screen_test.dart` already pumps `JournalScreen` and covers desktop detail width at `_desktop` and the two-column Goal tab.

**Decisions**

- Desktop Journal Detail drops the 760px cap and the centering. The entry card, private-entry cover, and reveal banner fill the padded detail pane, using the same 32px side margin the header already uses.
- Desktop Journaling Goal drops `kDesktopGoalMaxWidth` and the centering. The two-column row fills the padded goal pane. The left column stays 400px wide. History takes the remaining width. `kDesktopGoalMaxWidth` is removed from `lib/core/constants/layout.dart`.
- The two-column breakpoint stays `kDesktopGoalTwoColumnMinWidth`. The stacked desktop Goal layout, phone Journal Detail, and phone Journaling Goal stay as they are.
- The desktop Journaling Goal mock-up left column is a fixed 400px, matching the app. History is the remaining `1fr`. The 20px gap stays.
- Wide-layout tests use viewport width `kDesktopLayoutMinWidth + 800`. That width is past the old 760px and 1180px caps on `JournalScreen`, which the tests pump without the shell rail.

**Out of scope**

- Phone Journal Detail and phone Journaling Goal layouts, and the phone mock-ups for those screens.
- The stacked desktop Journaling Goal layout used below the two-column breakpoint.
- Sign-in, the journal editor, and dashboard card sizing.
- Mock-up and documentation updates for journal tabs, Mood Trend, Archive, Add Goal, and other screens this task does not change.

## Contract

- Desktop Journal Detail: the entry card, private-entry cover, and reveal banner have the same left edge as the mood badge and the same right edge as Make Private / Make Public. Their width is the detail pane width minus 64.
- Desktop Journaling Goal, two columns: Current Goal and Change Goal keep the 400px column and the left position they have at `_desktop`. History grows when the window grows. The two-column group stays left-aligned in the padded pane.
- Phone layouts and the stacked desktop Goal layout keep their current geometry.

**File order**

| Order | Step       | Status | Files |
| ----- | ---------- | ------ | ----- |
| 1     | [STEP-001] | complete | `lib/features/journal/ui/journal_entry_detail.dart`, then `test/features/journal/ui/journal_screen_test.dart` |
| 2     | [STEP-002] | complete | `lib/features/journal/ui/journal_screen.dart`, then `lib/core/constants/layout.dart`, then `test/features/journal/ui/journal_screen_test.dart` |
| 3     | [STEP-003] | complete | `docs/ui-mockups/desktop/journal.css`, then `docs/ui-mockups/desktop/journaling-goal.html` |
| 4     | [STEP-004] | complete | `docs/REQUIREMENTS.md` |

**Commit gate** — the agent commits each implementation step after the gate succeeds. A spot-check does not replace the gate.

```bash
make web
make check
```

`make check` already runs `flutter test` and the Firestore rules tests. Every commit-gate command must succeed with no warning or error before the agent commits that step, except the Firebase CLI notice that another emulator suite is already running for project `kws-hypomnema`. The rules tests start their own emulator on port 8180 while the dev suite stays on port 8080. That notice does not fail the gate.

## [STEP-001] Let desktop Journal Detail use the detail pane width

**Status:** complete

**Acceptance criteria:** On a desktop Journal Detail pane wider than the old 760px cap, the entry card’s left edge lines up with the mood badge and its right edge lines up with the Make Private / Make Public button. The same alignment holds for the private-entry cover and the reveal banner. Widening the window further continues to widen those blocks with the pane. Phone Journal Detail keeps its current layout.

**Files**

1. `lib/features/journal/ui/journal_entry_detail.dart` — `_widthBox` stops capping and centering the desktop card, cover, and banner.
2. `test/features/journal/ui/journal_screen_test.dart` — wide desktop alignment and growth, plus phone detail width.

**Change**

In `_widthBox`, when `card` is true, return the same full-width child the phone branch already uses: `SizedBox(width: double.infinity, child: child)`. Remove the `Align`, the 760 `ConstrainedBox`, and the centering. The header row, `_desktopDetailPane` padding, and phone `JournalEntryDetail` stay as they are.

In `test/features/journal/ui/journal_screen_test.dart`, keep the existing `_desktop` assertion that the detail card width is the detail pane width minus 64. Add cases at `Size(kDesktopLayoutMinWidth + 800, 800)` with a seeded public entry and with a private entry:

- Public entry: `journal-detail-card` width equals `journal-detail-pane` width minus 64. The card’s left edge equals the mood swatch’s left edge. The card’s right edge equals `journal-privacy`’s right edge.
- Private entry, cover showing: `journal-private-cover` has that same width and those same edges against the mood swatch and `journal-privacy`.
- After Show Content: `journal-private-banner` and `journal-detail-card` each have that same width and those same edges.
- Pump the public entry again at `Size(kDesktopLayoutMinWidth + 1000, 800)`. The card is wider than at `kDesktopLayoutMinWidth + 800`, and the alignment still holds.

Add a phone case at `_phone` that opens a public entry and asserts the paragraph column still uses the current 16px side padding of `JournalEntryDetail`.

**Spot-check**

```bash
flutter test test/features/journal/ui/journal_screen_test.dart
```

- At `kDesktopLayoutMinWidth + 800`, the public card, private cover, reveal banner, and revealed card line up with the mood badge and the privacy button, and each is the detail pane width minus 64.
- At `kDesktopLayoutMinWidth + 1000`, the public card is wider than at `kDesktopLayoutMinWidth + 800` and still aligned.
- The existing `_desktop` card-width assertion still holds.
- Phone Journal Detail still uses the current 16px side padding.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase emulator notice named above.

**Commit:** the agent commits after the commit-gate commands succeed with no warning or error.

## [STEP-002] Let desktop Journaling Goal use the goal pane width

**Status:** complete

**Acceptance criteria:** On a desktop Journaling Goal pane wide enough for two columns, Current Goal and Change Goal keep the same column width and left position they have at the current two-column widths. Widening the window widens the History card. The two-column group stays left-aligned in the padded pane as the window grows. The stacked desktop Journaling Goal layout and phone Journaling Goal keep their current layouts.

**Files**

1. `lib/features/journal/ui/journal_screen.dart` — the two-column Goal row fills the padded pane.
2. `lib/core/constants/layout.dart` — remove `kDesktopGoalMaxWidth`.
3. `test/features/journal/ui/journal_screen_test.dart` — wide two-column growth, stacked desktop, and phone Goal geometry.

**Change**

In `_goalPane`, when `desktopGoalTwoColumnForWidth` is true, return the existing `Row` with the 400px left column, the 20px gap, and the expanded History card. Remove the surrounding `Align` and the `ConstrainedBox` that applies `kDesktopGoalMaxWidth`. Leave the stacked desktop column, the phone column, and the goal-pane padding as they are.

Remove `kDesktopGoalMaxWidth` from `lib/core/constants/layout.dart`. Keep `kDesktopGoalTwoColumnMinWidth` and `desktopGoalTwoColumnForWidth`.

In `test/features/journal/ui/journal_screen_test.dart`, replace the assertion that `history.right - current.left` is at most `kDesktopGoalMaxWidth`. Keep the existing two-column placement checks at `_desktop`. Record Current Goal width and left, Change Goal width, and History width at `_desktop`. Then pump at `Size(kDesktopLayoutMinWidth + 800, 800)` and assert:

- Current Goal and Change Goal still have the recorded widths.
- Current Goal still has the recorded left edge.
- History is wider than the recorded History width.
- History’s right edge is the viewport width minus the 28px goal-pane padding.
- Current Goal and History still sit side by side.

Keep the existing stacked test at `_desktopStacked`. Add a phone Goal case at `_phone` that asserts Current Goal, Change Goal, and History still share the current stacked left edge and the current 16px side padding.

**Spot-check**

```bash
flutter test test/features/journal/ui/journal_screen_test.dart
```

- At `_desktop`, Current Goal and History still sit side by side.
- At `kDesktopLayoutMinWidth + 800`, the left column keeps the `_desktop` width and left edge, History is wider, and History’s right edge is the viewport width minus 28.
- The stacked desktop Goal page still stacks.
- Phone Goal still stacks with the current 16px side padding.
- `kDesktopGoalMaxWidth` is gone from application code and tests.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase emulator notice named above.

**Commit:** the agent commits after the commit-gate commands succeed with no warning or error.

## [STEP-003] Update the desktop Journal Detail and Journaling Goal mock-ups

**Status:** complete

**Acceptance criteria:** Desktop mock-ups for Journal Detail (`docs/ui-mockups/desktop/journal.html`, `journal-private.html`, and `journal.css`) show the entry card, private cover, and reveal banner using the available detail-pane width and aligned with the header. The desktop Journaling Goal mock-up (`docs/ui-mockups/desktop/journaling-goal.html`) shows the two-column layout using the available pane width, with Current Goal and Change Goal keeping their current column size and position and History growing with the pane. Phone mock-ups for Journal Detail and Journaling Goal keep their current layouts.

**Files**

1. `docs/ui-mockups/desktop/journal.css` — `.entry-detail` uses the available detail-pane width.
2. `docs/ui-mockups/desktop/journaling-goal.html` — `.goal-layout` uses the available page-body width.

**Change**

In `journal.css`, change `.entry-detail` so it no longer sets `max-width: 760px` or `margin: 0 auto`. Keep `width: 100%` and the existing column layout. `journal.html` and `journal-private.html` already wrap the header, card, cover, and banner in `.entry-detail` inside `.detail-pane`, so they pick up the new width without HTML edits. Phone pages import `journal.css` and do not use `.entry-detail`, so leave those files unchanged.

In `journaling-goal.html`, change `.goal-layout` to `grid-template-columns: 400px 1fr`, keep `gap: 20px` and `align-items: start`, and remove `max-width: 1180px` and `margin: 0 auto`. Leave `docs/ui-mockups/phone/journaling-goal.html` unchanged.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase emulator notice named above.

**Commit:** the agent commits after the commit-gate commands succeed with no warning or error.

## [STEP-004] Align REQUIREMENTS.md with the shipped journal layouts

**Status:** complete

**Acceptance criteria:** `docs/REQUIREMENTS.md` matches the Journal Detail and Journaling Goal layouts this task ships, including that the mock-ups show those screens.

**Files**

1. `docs/REQUIREMENTS.md` — Entry Details, Journaling Goal, desktop journal layout, and the mock-up sentence.

**Change**

Update Section 7.3 so Entry Details states that desktop Journal Detail uses the available detail-pane width: the entry card, private-entry cover, and reveal banner stay aligned with the mood badge and the Make Private / Make Public button. State that phone Entry Details keeps its current full-width layout.

Update Section 7.3 so Journaling Goal states that the desktop two-column layout uses the available pane width: Current Goal and Change Goal keep their column size and left position, and History grows with the pane. State that the stacked desktop layout and the phone layout stay as they are.

Update Section 7.5 desktop journal layout so it agrees with those two screens. Keep the sentence that the mock-ups in `docs/ui-mockups/desktop` and `docs/ui-mockups/phone` show each screen in both layouts, and make sure that sentence still holds after the mock-up updates in STEP-003.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase emulator notice named above.

**Commit:** the agent commits after the commit-gate commands succeed with no warning or error.
