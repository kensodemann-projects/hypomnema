# Pull request review

PR: https://github.com/kensodemann-projects/hypomnema/pull/96  
Issue: https://github.com/kensodemann-projects/hypomnema/issues/91

## Summary

Re-reviewed the resulting diff for using available desktop width on Journal Detail and Journaling Goal, including the Flutter layouts, widget tests, desktop mock-ups, and `docs/REQUIREMENTS.md`. Root `PLAN.md` was ignored. The change removes the old 760px and 1180px caps, keeps phone and stacked desktop layouts, and covers wide viewports for public and private Journal Detail. Analyzer is clean on the touched Dart files, and `test/features/journal/ui/journal_screen_test.dart` passed. Recommendation: **approve**.

## Finding counts

| Category                                   | Count |
| ------------------------------------------ | ----: |
| 🔒 Security concerns (immediate attention) |     0 |
| ⚡ Performance issues/optimizations        |     0 |
| 🧹 Code cleanup and maintainability        |     0 |
| 📚 Documentation gaps                      |     0 |
| ✅ Positive feedback                       |     3 |
| 🚨 Critical blockers                       |     0 |
| 💭 Questions for discussion                |     0 |
| **Total**                                  |     3 |

## Findings

### [POS-001]

**Issue:** The layout change is small and stays on the screens named by the issue.

**Suggestion:** Desktop Journal Detail fills the padded pane with a full-width `SizedBox` around the card, private cover, and reveal banner. The two-column Goal row fills the padded pane while Current Goal and Change Goal keep the 400px column. `kDesktopGoalMaxWidth` is gone from application code and tests. Phone Journal Detail, phone Journaling Goal, and stacked desktop Goal keep their previous trees.

**Why:** That matches the acceptance criteria without stretching a phone layout onto desktop or changing unrelated screens such as the journal editor.

### [POS-002]

**Issue:** The tests exercise widths past the old caps and derive those viewports from `kDesktopLayoutMinWidth`.

**Suggestion:** `_desktopWide` (`kDesktopLayoutMinWidth + 800`) and `_desktopWider` (`kDesktopLayoutMinWidth + 1000`) sit past the old 760px detail cap and 1180px Goal cap on `JournalScreen`. `_expectDesktopDetailBlockAligned` checks pane fill plus alignment with the mood badge and privacy button. The public card test and the private cover, banner, and card test both assert growth at the wider size. The Goal test records column width and left position, then checks that History grows and stays at the padded right edge. Phone padding tests guard the unchanged layouts.

**Why:** The earlier `_desktop` size did not exceed those caps, so these wider pumps are what lock the new behavior, including the private Journal Detail blocks.

### [POS-003]

**Issue:** Mock-ups and requirements were updated with the shipped layouts.

**Suggestion:** Desktop `journal.css` drops the 760px cap and centering on `.entry-detail`. Desktop `journaling-goal.html` drops the 1180px cap, uses a 400px left column, and lets History take the rest. Phone mock-ups stay unchanged; they import `journal.css` but do not use `.entry-detail` or `.goal-layout`. `docs/REQUIREMENTS.md` now describes the available-width Journal Detail and Journaling Goal layouts in sections 7.3 and 7.5.

**Why:** The issue asked for the mock-ups and requirements to stay in sync with the screens this task ships.
