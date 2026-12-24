# Review: Keep desktop Journal Editor Cancel and Save visible

Pull request: https://github.com/kensodemann-projects/hypomnema/pull/95

## Summary

Re-reviewed the resulting diff for PR 95 against `main`, covering the desktop Journal Editor layout in `lib/features/journal/ui/journal_editor.dart` and the matching widget tests, including the uncommitted tall-window shrink-wrap case. Root `PLAN.md` is ignored. The change pins the title, Close, Cancel, and Save on the desktop dialog and scrolls only the form body, matching the desktop mock-up and the phone editor’s pinned chrome. The short-window pin test and the tall-window `lessThan` height check cover both the reported defect and dialog shrink-wrap. Widget tests for the editor pass. Recommendation: **approve**.

## Finding counts

| Category                                   | Count |
| ------------------------------------------ | ----: |
| 🔒 Security concerns (immediate attention) |     0 |
| ⚡ Performance issues/optimizations        |     0 |
| 🧹 Code cleanup and maintainability        |     0 |
| 📚 Documentation gaps                      |     0 |
| ✅ Positive feedback                       |     2 |
| 🚨 Critical blockers                       |     0 |
| 💭 Questions for discussion                |     0 |
| **Total**                                  |     2 |

## Findings

[POS-001]

**Issue:** The desktop Journal Editor previously scrolled the title, form, and actions as one `ListView`, so Cancel and Save left a short window.

**Suggestion:** The new `_DesktopEditor` column keeps the title row and action row outside a `Flexible` `SingleChildScrollView`. `MainAxisSize.min` with `Flexible` lets a tall window keep a content-sized dialog, while a short window gives the leftover height to the form body. Width 720, 24px padding, and the 16px gaps stay in place. The phone editor is unchanged.

**Why:** This matches the desktop mock-up structure: pinned header, scrolling `.dialog-body`, pinned actions. It also lines the desktop form scroll up with the phone editor’s `journal-form` `SingleChildScrollView`.

[POS-002]

**Issue:** The layout change needed tests that the chrome stays put, that a tall window still shrink-wraps the dialog, and that existing desktop flows still reach controls that can now sit below the fold.

**Suggestion:** The short-window test records the title, Close, Cancel, and Save rects, scrolls `journal-form`, and asserts those rects stay fixed while a form field moves. The tall-window test opens the desktop editor at `Size(kDesktopLayoutMinWidth + 680, 1400)` and asserts the dialog height is less than `size.height - 64`. That bound is enough to catch a dialog that stretches to the inset viewport; an exact pixel height would mainly track font and control metrics. The desktop contract test now expects a `SingleChildScrollView` and still checks the 24px content inset. Desktop Private save tests scroll the switch into view before tapping it.

**Why:** Those checks cover the reported defect, keep the content-sized dialog from regressing into a full-height sheet, and keep the existing save paths working after the form body became the only scrolling region.
