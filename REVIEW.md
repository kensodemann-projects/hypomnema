# Review: Keep desktop Journal Editor Cancel and Save visible

Pull request: https://github.com/kensodemann-projects/hypomnema/pull/95

## Summary

Reviewed the resulting diff for PR 95 against `main`, covering the desktop Journal Editor layout in `lib/features/journal/ui/journal_editor.dart` and the matching widget tests. Root `PLAN.md` is ignored. The change pins the title, Close, Cancel, and Save on the desktop dialog and scrolls only the form body, matching the desktop mock-up and the phone editor’s pinned chrome. Widget tests for the editor pass, including the new short-window case at 1280×800. Recommendation: **approve**.

## Finding counts

| Category                                   | Count |
| ------------------------------------------ | ----: |
| 🔒 Security concerns (immediate attention) |     0 |
| ⚡ Performance issues/optimizations        |     0 |
| 🧹 Code cleanup and maintainability        |     1 |
| 📚 Documentation gaps                      |     0 |
| ✅ Positive feedback                       |     2 |
| 🚨 Critical blockers                       |     0 |
| 💭 Questions for discussion                |     0 |
| **Total**                                  |     3 |

## Findings

[CLN-001]

**Issue:** The desktop dialog still shrink-wraps when the form fits a tall window, but the new tests only cover the short 800-tall viewport. A later change from `Flexible` to `Expanded`, or from `MainAxisSize.min` to the default max size, would stretch the dialog to the full available height without failing the current suite.

**Suggestion:** Add a tall-window case that opens the desktop editor and asserts the dialog is shorter than the viewport minus the vertical inset. For example, at `Size(kDesktopLayoutMinWidth + 680, 1400)`:

```dart
final material = find.descendant(
  of: find.byKey(_editorKey),
  matching: find.byType(Material),
);
expect(tester.getSize(material.first).height, lessThan(1400 - 64));
```

**Why:** Shrink-wrapping is part of the current desktop dialog behavior. Locking it in a test keeps a tall window from regressing into a full-height sheet while the short-window pin tests still pass.

[POS-001]

**Issue:** The desktop Journal Editor previously scrolled the title, form, and actions as one `ListView`, so Cancel and Save left a short window.

**Suggestion:** The new `_DesktopEditor` column keeps the title row and action row outside a `Flexible` `SingleChildScrollView`. `MainAxisSize.min` with `Flexible` lets a tall window keep a content-sized dialog, while a short window gives the leftover height to the form body. Width 720, 24px padding, and the 16px gaps stay in place. The phone editor is unchanged.

**Why:** This matches the desktop mock-up structure: pinned header, scrolling `.dialog-body`, pinned actions. It also lines the desktop form scroll up with the phone editor’s `journal-form` `SingleChildScrollView`.

[POS-002]

**Issue:** The layout change needed tests that the chrome stays put and that existing desktop flows still reach controls that can now sit below the fold.

**Suggestion:** The short-window test records the title, Close, Cancel, and Save rects, scrolls `journal-form`, and asserts those rects stay fixed while a form field moves. The desktop contract test now expects a `SingleChildScrollView` and still checks the 24px content inset. Desktop Private save tests scroll the switch into view before tapping it.

**Why:** Those checks cover the reported defect directly and keep the existing save paths working after the form body became the only scrolling region.
