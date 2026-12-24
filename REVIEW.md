# Pull request review

PR: https://github.com/kensodemann-projects/hypomnema/pull/93  
Issue: #92 — Update desktop mock-ups for Mood Trend, Add Goal, and Edit Goal

## Summary

Re-reviewed the resulting diff against `main` for the desktop Mood Trend, Add Goal, and Edit Goal mock-ups, plus `docs/REQUIREMENTS.md` §7.5, the desktop mock-up index, and the later dialog-scroll follow-up. Root `PLAN.md` was ignored. Mood Trend still uses the padded page width, the empty Mood Trend card still fills the page body, and the six Add Goal and Edit Goal mock-ups open as centered 720px dialogs. Those goal dialogs, and the Journal Editor, now pin the title and actions and scroll only the form body, so Cancel, Save, and Add Goal stay visible at 1280×800 and 1600×1000. Requirements and the index describe the accepted goal-dialog presentation, and phone mock-ups and Flutter code are unchanged. **Comment-only:** the earlier clipped-action blocker is resolved. One remaining question is that issue #92 said the Journal Editor mock-up stays as it is, and this PR now changes that page.

## Finding counts

| Category                                   | Count |
| ------------------------------------------ | ----: |
| 🔒 Security concerns (immediate attention) |     0 |
| ⚡ Performance issues/optimizations        |     0 |
| 🧹 Code cleanup and maintainability        |     0 |
| 📚 Documentation gaps                      |     0 |
| ✅ Positive feedback                       |     4 |
| 🚨 Critical blockers                       |     0 |
| 💭 Questions for discussion                |     1 |
| **Total**                                  |     5 |

## Findings

### [POS-001]

**Issue:** Desktop Mood Trend needed to use the available page width.  
**Suggestion:** `mood-trend.html` still drops the 1040px cap and centering. At a 1600px-wide window the summary cards and chart run from the padded page-body edges (1456px content width). Range switching still updates the chart title, summary values, and 90-day copy. `mood-trend-empty.html` is unchanged and its empty card still fills the expanding page body.  
**Why:** This matches the issue’s wide-layout rule and keeps the empty state consistent with the filled page.

### [POS-002]

**Issue:** Add Goal and Edit Goal needed to leave the 480px right-hand sheets, and the first review found that the new dialogs hid their actions on common window heights.  
**Suggestion:** All six mock-ups use the centered `.dialog.dialog-wide` structure, with a `.dialog-body` that scrolls while the title and `dialog-actions` stay pinned. At 1280×800, every Add Goal mock-up and `goal-edit-upcoming.html` keep Cancel / Save / Add Goal on screen; scrolling the body reaches the remaining fields and banners. `goal-edit.html` fits without body scroll. Fields, type cards, banners, locked controls, and Cancel / Save / Close destinations are preserved. Unused `.sheet*` rules are gone, and the overlay comment in `shared.css` now says `DIALOGS`.  
**Why:** Later implementation now has a desktop editor-dialog pattern whose primary actions stay reachable on a typical laptop window.  
**Documentation:** https://www.w3.org/WAI/ARIA/apg/patterns/dialog-modal/

### [POS-003]

**Issue:** Requirements and the desktop index had to describe the accepted presentation.  
**Suggestion:** `docs/REQUIREMENTS.md` §7.5 says Add Goal and Edit Goal open as centered dialogs at 720px, and the phone bullets are unchanged. `docs/ui-mockups/desktop/index.html` describes them as centered 720px modals consistent with the Journal Editor. The PR does not change phone mock-ups, Flutter code, or the other out-of-scope desktop screens named in the issue. Shorter utility dialogs such as `dialog-resource.html` still use the original 520px dialog without `.dialog-body`.  
**Why:** The written layout rules match the revised goal mock-ups that later Mood Trend, Add Goal, and Edit Goal work will follow.

### [POS-004]

**Issue:** The Journal Editor uses the same 720px dialog chrome as the new goal dialogs.  
**Suggestion:** `journal-editor.html` now wraps its fields in `.dialog-body`, so at 1280×800 Cancel and Save stay visible while the Private switch remains reachable by scrolling the body. I'm Stuck still changes the prompt.  
**Why:** The editor and the goal forms now share one tall-dialog scroll behavior, which keeps the desktop mock-up set consistent.

### [QST-001]

**Issue:** Issue #92 says Goal-detail, Archive, Dashboard, Sign-in, and Journal Editor mock-ups stay as they are. This PR now changes `docs/ui-mockups/desktop/journal-editor.html` so the editor uses the same pinned-header and pinned-actions layout as Add Goal and Edit Goal.  
**Suggestion:** Confirm that the Journal Editor change is accepted as part of this pull request, or move it to a separate change if #92 should stay limited to Mood Trend, Add Goal, and Edit Goal.  
**Why:** The editor update is small and keeps the 720px dialogs consistent, but it is outside the issue’s stated file scope.
