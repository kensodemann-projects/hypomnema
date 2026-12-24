# Pull request review

PR: https://github.com/kensodemann-projects/hypomnema/pull/96  
Issue: https://github.com/kensodemann-projects/hypomnema/issues/91

## Summary

Reviewed the resulting diff for using available desktop width on Journal Detail and Journaling Goal, including the Flutter layouts, widget tests, desktop mock-ups, and `docs/REQUIREMENTS.md`. Root `PLAN.md` was ignored. The change removes the old 760px and 1180px caps, keeps phone and stacked desktop layouts, and adds wide-viewport coverage. Analyzer is clean on the touched Dart files, and `test/features/journal/ui/journal_screen_test.dart` passed. Recommendation: **approve**. Remaining notes are small cleanup and coverage items.

## Finding counts

| Category                                   | Count |
| ------------------------------------------ | ----: |
| 🔒 Security concerns (immediate attention) |     0 |
| ⚡ Performance issues/optimizations        |     0 |
| 🧹 Code cleanup and maintainability        |     2 |
| 📚 Documentation gaps                      |     0 |
| ✅ Positive feedback                       |     3 |
| 🚨 Critical blockers                       |     0 |
| 💭 Questions for discussion                |     0 |
| **Total**                                  |     5 |

## Findings

### [CLN-001]

**Status:** Complete

**Issue:** After the desktop cap is removed, `_widthBox` in `lib/features/journal/ui/journal_entry_detail.dart` no longer branches on `card`. Phone and desktop both return `SizedBox(width: double.infinity, child: child)`.

**Suggestion:** Keep the helper if it still names the “fill the padded column” intent, or inline that `SizedBox` at the call sites now that both form factors share one path.

```dart
Widget _widthBox({required Widget child}) {
  return SizedBox(width: double.infinity, child: child);
}
```

**Why:** The old `card` split was the reason this helper existed. Leaving a one-line wrapper is harmless, but the next reader may look for a remaining desktop constraint that is no longer there.

### [CLN-002]

**Issue:** The wide public-entry test re-pumps at `_desktopWider` and asserts that the detail card grows. The wide private-entry test checks cover, banner, and card alignment at `_desktopWide` only.

**Suggestion:** After the private cover, banner, and card alignment checks, pump again at `_desktopWider` and assert that those three blocks grow, matching the public-card test.

```dart
final coverWidth = tester
    .getSize(find.byKey(const Key('journal-private-cover')))
    .width;
await _pumpJournalScreen(
  tester,
  size: _desktopWider,
  repository: _seededJournal(),
  clock: () => DateTime(2026, 11, 14, 12),
);
await tester.tap(find.byKey(const Key('journal-entry-private')));
await tester.pumpAndSettle();
expect(
  tester.getSize(find.byKey(const Key('journal-private-cover'))).width,
  greaterThan(coverWidth),
);
```

**Why:** Issue #91 asks that widening the window continue to widen the card, private cover, and reveal banner. The public card already locks that growth; the private blocks share `_widthBox`, so a matching assertion would keep that acceptance criterion covered if the private path later diverges.

### [POS-001]

**Issue:** The layout change is small and stays on the screens named by the issue.

**Suggestion:** Desktop Journal Detail now fills the padded pane through `_widthBox`, and the two-column Goal row fills the padded pane while Current Goal and Change Goal keep the 400px column. `kDesktopGoalMaxWidth` is gone from application code and tests. Phone Journal Detail, phone Journaling Goal, and stacked desktop Goal keep their previous trees.

**Why:** That matches the acceptance criteria without stretching a phone layout onto desktop or changing unrelated screens such as the journal editor.

### [POS-002]

**Issue:** The new tests exercise widths past the old caps and derive those viewports from `kDesktopLayoutMinWidth`.

**Suggestion:** `_desktopWide` (`kDesktopLayoutMinWidth + 800`) and `_desktopWider` (`kDesktopLayoutMinWidth + 1000`) sit past the old 760px detail cap and 1180px Goal cap on `JournalScreen`. `_expectDesktopDetailBlockAligned` checks pane fill plus alignment with the mood badge and privacy button. The Goal test records column width and left position, then checks that History grows and stays at the padded right edge. Phone padding tests guard the unchanged layouts.

**Why:** The earlier `_desktop` size did not exceed those caps, so these wider pumps are what lock the new behavior.

### [POS-003]

**Issue:** Mock-ups and requirements were updated with the shipped layouts.

**Suggestion:** Desktop `journal.css` drops the 760px cap and centering on `.entry-detail`. Desktop `journaling-goal.html` drops the 1180px cap, uses a 400px left column, and lets History take the rest. Phone mock-ups stay unchanged; they import `journal.css` but do not use `.entry-detail` or `.goal-layout`. `docs/REQUIREMENTS.md` now describes the available-width Journal Detail and Journaling Goal layouts in sections 7.3 and 7.5.

**Why:** The issue asked for the mock-ups and requirements to stay in sync with the screens this task ships.
