# PLAN-92 — Update desktop mock-ups for Mood Trend, Add Goal, and Edit Goal

Issue: [#92](https://github.com/kensodemann-projects/hypomnema/issues/92) (OPEN). Related: [#91](https://github.com/kensodemann-projects/hypomnema/issues/91).

Desktop Mood Trend in `docs/ui-mockups/desktop/mood-trend.html` wraps the summary cards and chart in `.trend-wrap`, which sets `max-width: 1040px` and `margin: 0 auto`, so a wide window leaves unused space beside that column. `docs/ui-mockups/desktop/mood-trend-empty.html` already places its empty card in `.page-body` with no width cap. Desktop Add Goal and Edit Goal (`goal-add.html`, `goal-add-frequency.html`, `goal-add-accumulation.html`, `goal-add-avoidance.html`, `goal-edit.html`, `goal-edit-upcoming.html`) open as right-hand sheets: `aside.sheet` inside `.scrim.sheet-scrim`, with `.sheet` in `docs/ui-mockups/desktop/shared.css` fixed at 480px. The Journal Editor in `docs/ui-mockups/desktop/journal-editor.html` opens as a centered `.dialog.dialog-wide` at 720px. `docs/ui-mockups/desktop/index.html` and `docs/REQUIREMENTS.md` §7.5 still call Add Goal and Edit Goal side sheets.

**Decisions**

- Mood Trend drops the 1040px cap and the centering. `.trend-wrap` keeps its column layout and 20px gap and uses the padded `.page-body` width. `mood-trend-empty.html` stays as it is unless a review of that page finds the empty card does not fill the expanding page body.
- Add Goal and Edit Goal use the Journal Editor overlay: `.scrim` (centered), `div.dialog.dialog-wide`, a title row with the close control, the existing form fields, and `.dialog-actions` for Cancel and the primary button. Sheet classes (`sheet`, `sheet-scrim`, `sheet-header`, `sheet-title`, `sheet-body`, `sheet-footer`) leave those six pages.
- Those six mock-ups start at the existing `.dialog-wide` width of 720px. Review of STEP-002 and STEP-003 may change that width. If the accepted width is not 720px, give Add Goal and Edit Goal their own width and leave `.dialog-wide` at 720px so the Journal Editor stays as it is.
- After the mock-up visuals are accepted, STEP-004 writes the accepted width and the centered-dialog presentation into `index.html` and `docs/REQUIREMENTS.md`.
- Unused `.sheet*` rules leave `shared.css` once no desktop mock-up uses them.

**Out of scope**

- Flutter application code.
- Phone mock-ups.
- Goal-detail, Archive, Dashboard, Sign-in, and Journal Editor mock-ups.
- Journal Entries, Journal Detail, and Journaling Goal mock-ups and requirements, which stay with issue #91.
- `HIGH_LEVEL_PLAN.md`.

## Contract

- On a wide desktop window, `mood-trend.html` uses the available page width. The chart and summary cards are not held in a centered 1040px column.
- `mood-trend-empty.html` continues to use the expanding page body.
- Each of the six desktop Add Goal and Edit Goal mock-ups opens as a centered modal. The overlay is centered. The form is not a 480px right-hand sheet.
- Those modals start at 720px. The accepted mock-ups show the width chosen after visual review.
- `docs/REQUIREMENTS.md` describes the accepted Add Goal and Edit Goal presentation and does not call them side sheets.
- `docs/ui-mockups/desktop/index.html` describes Add Goal and Edit Goal as centered modals.

**File order**

| Order | Step       | Status | Files |
| ----- | ---------- | ------ | ----- |
| 1     | [STEP-001] | complete | `docs/ui-mockups/desktop/mood-trend.html` |
| 2     | [STEP-002] | complete | `docs/ui-mockups/desktop/goal-add.html`, then `goal-add-frequency.html`, then `goal-add-accumulation.html`, then `goal-add-avoidance.html` |
| 3     | [STEP-003] | complete | `docs/ui-mockups/desktop/goal-edit.html`, then `goal-edit-upcoming.html`, then `docs/ui-mockups/desktop/shared.css` |
| 4     | [STEP-004] | complete | `docs/ui-mockups/desktop/index.html`, then `docs/REQUIREMENTS.md` |

**Commit gate** — the agent commits each implementation step after the gate succeeds. A spot-check does not replace the gate.

```bash
make web
make check
```

`make check` already runs `flutter test` and the Firestore rules tests. Every commit-gate command must succeed with no warning or error before the agent commits that step, except the Firebase CLI notice that another emulator suite is already running for project `kws-hypomnema`. The rules tests start their own emulator on port 8180 while the dev suite stays on port 8080. That notice does not fail the gate.

## [STEP-001] Let desktop Mood Trend use the page width

**Status:** complete

**Acceptance criteria:** On a wide desktop window, `mood-trend.html` uses the available page width. The chart and summary cards sit in the padded page body and are not held in a centered 1040px column. `mood-trend-empty.html` continues to use the expanding page body. Range switching, chart drawing, and the summary values stay as they are.

**Files**

1. `docs/ui-mockups/desktop/mood-trend.html` — `.trend-wrap` uses the available page-body width.

**Change**

In `mood-trend.html`, change `.trend-wrap` so it no longer sets `max-width: 1040px` or `margin: 0 auto`. Keep `width: 100%`, `display: flex`, `flex-direction: column`, and `gap: 20px`. Leave the stats row, chart card, range buttons, and the `show` script as they are.

Open `mood-trend-empty.html` on a wide window. Leave that file unchanged when the empty card already sits in the expanding `.page-body`. Change it only if that review finds the empty card does not fill the available page width with the page padding.

Leave phone Mood Trend mock-ups unchanged.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase emulator notice named above.

**Commit:** the agent commits after the commit-gate commands succeed with no warning or error.

## [STEP-002] Open desktop Add Goal as a centered modal

**Status:** complete

**Acceptance criteria:** `goal-add.html`, `goal-add-frequency.html`, `goal-add-accumulation.html`, and `goal-add-avoidance.html` each open as a centered modal over the dashboard, not as a right-hand side sheet. Each modal starts at 720px. The type cards, fields, banners, Cancel, Add Goal, and Close still go to the same pages they use today.

**Files**

1. `docs/ui-mockups/desktop/goal-add.html` — Target Value Add Goal uses a centered 720px dialog.
2. `docs/ui-mockups/desktop/goal-add-frequency.html` — Frequency Add Goal uses the same dialog.
3. `docs/ui-mockups/desktop/goal-add-accumulation.html` — Accumulation Add Goal uses the same dialog.
4. `docs/ui-mockups/desktop/goal-add-avoidance.html` — Avoidance Add Goal uses the same dialog.

**Change**

On each of those four pages, replace the sheet overlay with the Journal Editor pattern from `journal-editor.html`:

- Keep the existing `iframe.bg-frame` of `dashboard.html`.
- Change `.scrim.sheet-scrim` to `.scrim`.
- Change `aside.sheet` to `div.dialog.dialog-wide`, keeping `role="dialog"` and `aria-labelledby`.
- Replace `.sheet-header` / `.sheet-title` with a title row like the Journal Editor: the Add Goal heading, then the close control that still links to `dashboard.html`.
- Keep the current form fields, type-card links, and type-specific styles.
- Replace `.sheet-footer` with `.dialog-actions`. Cancel and Add Goal keep their current `dashboard.html` links and labels.

Leave `.dialog-wide` at 720px. Leave Edit Goal pages, `shared.css` sheet rules, phone Add Goal mock-ups, and the Journal Editor unchanged in this step.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase emulator notice named above.

**Commit:** the agent commits after the commit-gate commands succeed with no warning or error.

## [STEP-003] Open desktop Edit Goal as a centered modal

**Status:** complete

**Acceptance criteria:** `goal-edit.html` and `goal-edit-upcoming.html` each open as a centered modal, not as a right-hand side sheet. Each modal uses the same width as the accepted Add Goal modals, starting at 720px. Locked fields, banners, Cancel, Save, and Close still go to the same pages they use today. No desktop mock-up still uses the sheet classes.

**Files**

1. `docs/ui-mockups/desktop/goal-edit.html` — active Edit Goal uses a centered dialog.
2. `docs/ui-mockups/desktop/goal-edit-upcoming.html` — upcoming Edit Goal uses the same dialog.
3. `docs/ui-mockups/desktop/shared.css` — remove unused sheet rules.

**Change**

Convert `goal-edit.html` and `goal-edit-upcoming.html` with the same overlay mapping as STEP-002. Keep each page’s current background iframe (`goal-frequency.html` and `goal-upcoming.html`), form fields, locked controls, banners, and Cancel / Save / Close links.

Use the width accepted on the Add Goal mock-ups. If that width is still 720px, use `.dialog.dialog-wide`. If review chose a different width, apply that same width on these two pages and leave `.dialog-wide` at 720px.

After both Edit Goal pages no longer use sheet classes, remove `.sheet`, `.sheet-header`, `.sheet-title`, `.sheet-body`, `.sheet-footer`, and `.scrim.sheet-scrim` from `shared.css`. Leave `.dialog`, `.dialog-wide`, and `.scrim` as they are.

Leave phone Edit Goal mock-ups and the Journal Editor unchanged.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase emulator notice named above.

**Commit:** the agent commits after the commit-gate commands succeed with no warning or error.

## [STEP-004] Align the desktop index and REQUIREMENTS.md with the accepted mock-ups

**Status:** complete

**Acceptance criteria:** `docs/ui-mockups/desktop/index.html` describes Add Goal and Edit Goal as centered modals. `docs/REQUIREMENTS.md` describes the accepted Add Goal and Edit Goal presentation, including the accepted modal width, and does not call them side sheets. Phone requirements stay as they are.

**Files**

1. `docs/ui-mockups/desktop/index.html` — desktop layout proposal names Add Goal and Edit Goal as centered modals.
2. `docs/REQUIREMENTS.md` — §7.5 desktop layout, plus any other sentence that still describes Add Goal or Edit Goal as side sheets.

**Change**

In `index.html`, update the desktop layout bullet so Add Goal and Edit Goal are centered modals, consistent with the Journal Editor, at the width accepted on the mock-ups. Keep the rest of that bullet.

In `docs/REQUIREMENTS.md` §7.5, replace the desktop sentence that Add Goal and Edit Goal open as side sheets. State that they open as centered dialogs at the accepted width, and keep entry forms, resources, and confirmations as dialogs. Search the rest of `docs/REQUIREMENTS.md` for any other sentence that still describes desktop Add Goal or Edit Goal as side sheets and update that sentence the same way. Leave the phone layout bullets unchanged.

Leave `HIGH_LEVEL_PLAN.md` unchanged.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase emulator notice named above.

**Commit:** the agent commits after the commit-gate commands succeed with no warning or error.
