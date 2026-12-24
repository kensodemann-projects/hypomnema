# Pull request review

PR: https://github.com/kensodemann-projects/hypomnema/pull/93  
Issue: #92 — Update desktop mock-ups for Mood Trend, Add Goal, and Edit Goal

## Summary

Reviewed the resulting diff against `main` for the desktop Mood Trend, Add Goal, and Edit Goal mock-ups, plus `docs/REQUIREMENTS.md` §7.5 and the desktop mock-up index. Root `PLAN.md` was ignored. Mood Trend now uses the padded page width, the empty Mood Trend card still fills the page body, and all six Add Goal and Edit Goal mock-ups open as centered 720px dialogs that match the Journal Editor chrome. Requirements and the index describe that presentation, and phone mock-ups and Flutter code are unchanged. **Request changes:** on common desktop window heights the taller goal dialogs clip Cancel / Save / Add Goal, and on a 1000px-tall window the Accumulation form also hides those actions. Later implementation is meant to follow these mock-ups, so the accepted dialogs need a layout that keeps the actions reachable.

## Finding counts

| Category                                   | Count |
| ------------------------------------------ | ----: |
| 🔒 Security concerns (immediate attention) |     0 |
| ⚡ Performance issues/optimizations        |     0 |
| 🧹 Code cleanup and maintainability        |     1 |
| 📚 Documentation gaps                      |     0 |
| ✅ Positive feedback                       |     3 |
| 🚨 Critical blockers                       |     1 |
| 💭 Questions for discussion                |     1 |
| **Total**                                  |     6 |

## Findings

### [CLN-001]

**Status:** complete

**Issue:** `docs/ui-mockups/desktop/shared.css` still labels the overlay section `DIALOGS & SHEETS` after the sheet rules were removed.  
**Suggestion:** Rename the comment to match the remaining rules, for example `/* ===== DIALOGS (rendered over an iframe of the parent screen) ===== */`.  
**Why:** The unused sheet classes are gone, so the old heading now points at a pattern the mock-ups no longer use.

### [POS-001]

**Issue:** Desktop Mood Trend needed to use the available page width.  
**Suggestion:** The change in `mood-trend.html` drops the 1040px cap and centering. At a 1600px-wide window the summary cards and chart run from the padded page-body edges (1456px content width). Range switching still updates the chart title, summary values, and 90-day copy. `mood-trend-empty.html` was left unchanged and its empty card still fills the expanding page body.  
**Why:** This matches the issue’s wide-layout rule and keeps the empty state consistent with the filled page.

### [POS-002]

**Issue:** Add Goal and Edit Goal needed to leave the 480px right-hand sheets.  
**Suggestion:** All six mock-ups now use the same centered `.dialog.dialog-wide` structure as `journal-editor.html`, including the title row, Close control, and `dialog-actions`. Fields, type cards, banners, locked controls, and Cancel / Save / Close destinations are preserved. Unused `.sheet*` rules were removed from `shared.css`. Type-card links still switch among the Add Goal variants.  
**Why:** The mock-ups now give later implementation one desktop editor-dialog pattern instead of a separate sheet layout.

### [POS-003]

**Issue:** Requirements and the desktop index had to describe the accepted presentation.  
**Suggestion:** `docs/REQUIREMENTS.md` §7.5 now says Add Goal and Edit Goal open as centered dialogs at 720px, and the phone bullets are unchanged. `docs/ui-mockups/desktop/index.html` describes them as centered 720px modals consistent with the Journal Editor. The PR does not change phone mock-ups, Flutter code, or the out-of-scope desktop screens named in the issue.  
**Why:** The written layout rules now match the revised mock-ups that later Mood Trend, Add Goal, and Edit Goal work will follow.

### [BLK-001]

**Status:** solved

**Issue:** The new 720px goal dialogs scroll as a single block, so Cancel, Save, and Add Goal drop out of view when the form is taller than the window. The previous sheets kept a sticky footer. At 1600×1000, `goal-add.html` clips the action row and `goal-add-accumulation.html` hides the actions and part of the Upcoming banner. At 1280×800, every Add Goal mock-up and `goal-edit-upcoming.html` clip the actions; `goal-edit.html` still fits. The Journal Editor also overflows at 800px, but these goal forms are taller, and this change is what later Add Goal and Edit Goal implementation will copy.  
**Suggestion:** Keep the header and actions pinned and scroll only the form body. One way to do that in the mock-ups:

```css
.dialog-wide {
  width: 720px;
  overflow: hidden;
}
.dialog-body {
  overflow-y: auto;
  display: flex;
  flex-direction: column;
  gap: 16px;
  min-height: 0;
}
```

```html
<div class="dialog dialog-wide" role="dialog" aria-labelledby="dlg-title">
  <div style="display:flex;align-items:center;gap:12px">…title and Close…</div>
  <div class="dialog-body">
    …fields, type cards, banners…
  </div>
  <div class="dialog-actions">…Cancel and Save / Add Goal…</div>
</div>
```

Apply that structure to the six goal mock-ups, then recheck them at about 1280×800 and 1600×1000 so the actions stay visible without scrolling the whole dialog.  
**Why:** These pages are the layout spec for unbuilt screens. A mock-up that hides the primary actions on a typical laptop window will send later implementation toward a dialog that is hard to complete.  
**Documentation:** https://www.w3.org/WAI/ARIA/apg/patterns/dialog-modal/

### [QST-001]

**Status:** closed — not a problem

**Issue:** `.dialog-wide` is a fixed `720px` with no `max-width`. Desktop layout in the app starts just above 600px, so a 720px dialog can overflow a narrow desktop window. The Journal Editor mock-up already uses that same rule.  
**Suggestion:** Decide whether these mock-ups should show a shrink rule such as `width: min(720px, calc(100vw - 32px))`, or whether the fixed 720px width is enough until Flutter implementation.  
**Why:** The issue asked for a 720px starting width. A narrow-desktop overflow rule would make the mock-ups a more complete spec if that case matters for the first desktop layout.
