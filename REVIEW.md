# Pull request review

Review of [Use available desktop width on Journal Detail and Journaling Goal](https://github.com/kensodemann-projects/hypomnema/pull/96) against `main`. Scope is the resulting diff for issue #91. Root `PLAN.md` is ignored.

## Summary

This pull request drops the desktop Journal Detail 760px cap and the Journaling Goal 1180px two-column cap so those screens keep using the padded pane as the window grows. The entry card, private-entry cover, and reveal banner fill the detail pane and stay aligned with the mood badge and the privacy button. On the two-column Goal layout, Current Goal and Change Goal keep the 400px column, and History grows with the pane. Phone layouts, the stacked desktop Goal layout, mock-ups, and `docs/REQUIREMENTS.md` are updated to match. Widget tests for `journal_screen_test.dart` passed locally, and CI is green. Recommendation: **approve**. One optional test gap remains: the private cover and reveal banner are checked at a wide width, while only the public card is checked again after a further widen.

## Finding counts

| Category                                   | Count |
| ------------------------------------------ | ----: |
| 🔒 Security concerns (immediate attention) |     0 |
| ⚡ Performance issues/optimizations        |     0 |
| 🧹 Code cleanup and maintainability        |     1 |
| 📚 Documentation gaps                      |     0 |
| ✅ Positive feedback                       |     3 |
| 🚨 Critical blockers                       |     0 |
| 💭 Questions for discussion                |     0 |
| **Total**                                  |     4 |

## Findings

[CLN-001]

**Issue:** The wide private-entry test checks that the cover, reveal banner, and card fill the padded pane at `_desktopWide`, and the public-card test then pumps `_desktopWider` to confirm growth. The private cover and banner are not measured again after that further widen. Issue #91 asks that widening the window continue to widen those blocks with the pane.

**Suggestion:** After the private cover, banner, and card alignment checks, pump `_desktopWider` and repeat `_expectDesktopDetailBlockAligned` for the visible private blocks. For example:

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
_expectDesktopDetailBlockAligned(
  tester,
  const Key('journal-private-cover'),
);
```

Then reveal content and repeat the same growth check for `journal-private-banner` and `journal-detail-card`.

**Why:** Cover, banner, and card share `_widthBox`, so a regression that recapped only one private block could still pass the current fill-at-one-width assertions. Rechecking after a further widen would lock the same growth guarantee already used for the public card.

[POS-001]

**Issue:** Desktop Journal Detail and Journaling Goal previously stopped at fixed maxima and recentered, so the content drifted away from the header and the pane edges.

**Suggestion:** The change removes the 760px `ConstrainedBox` in `JournalEntryDetail._widthBox` and the `kDesktopGoalMaxWidth` wrapper in `_goalPane`, then deletes that unused constant from `lib/core/constants/layout.dart`. `_widthBox` still returns `SizedBox(width: double.infinity)`, which keeps the card, cover, and banner stretched under the start-aligned detail `Column`. The two-column Goal row still uses the 400px left column and an expanded History card.

**Why:** The desktop detail header already spanned the padded pane. Letting the blocks below it use that same width restores the alignment the issue asked for, and History can keep using leftover width as the window grows. Phone Journal Detail still uses the unchanged `card: false` path, and stacked desktop Goal still returns the stacked column.

[POS-002]

**Issue:** Width behavior is easy to regress if tests only pump one desktop size.

**Suggestion:** The new tests derive `_desktopWide` and `_desktopWider` from `kDesktopLayoutMinWidth`, check that the public card fills the pane and grows, check private cover/banner/card alignment at the wide size, keep phone detail and phone Goal padding, and extend the two-column Goal test so Current Goal and Change Goal keep width and left position while History grows to the 28px pane edge. Existing stacked Goal tests still cover the narrow desktop arrangement.

**Why:** Those cases match the acceptance criteria that the content should fill, stay aligned, keep growing, and leave phone and stacked layouts alone. `kDesktopGoalMaxWidth` is gone from application code and tests.

[POS-003]

**Issue:** The desktop mock-ups and requirements would otherwise keep describing the old capped layouts.

**Suggestion:** `docs/ui-mockups/desktop/journal.css` lets `.entry-detail` use the full detail pane, `docs/ui-mockups/desktop/journaling-goal.html` uses a 400px first column and drops the 1180px cap, and `docs/REQUIREMENTS.md` records the available-width Journal Detail and Journaling Goal layouts in both the Journal section and the desktop layout section. Phone mock-ups do not use `.entry-detail` or `.goal-layout`, so they stay on the unchanged phone layouts. The existing sentence that the mock-ups show each screen remains true.

**Why:** Issue #91 included keeping mock-ups and requirements in sync. The Goal mock-up also now matches the shipped 400px column instead of the older `minmax(360px, 440px)` range.
