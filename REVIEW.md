# Review: PR #57 — Make journal rows, the detail mood, and the mood picker accessible

**Scope:** Diff for [PR #57](https://github.com/kensodemann-projects/hypomnema/pull/57) against `main`, evaluated against [#49](https://github.com/kensodemann-projects/hypomnema/issues/49) acceptance criteria and expected keyboard/screen-reader behavior.

## Summary

The PR implements the three accessibility surfaces called out in #49—journal list rows, entry-detail mood swatch, and editor mood picker—with semantics and focus behavior that match the issue’s expected announcements and interaction model. List rows are a single button with a composite label and correct desktop-only `selected` exposure; detail swatches are display-only `Mood {n}` nodes; the picker is a `radioGroup` with roving tab focus, arrow-key navigation that does not change the value until Space or tap, labels including `Awful`/`Great`, and a distinct focus ring for focused-but-unselected options. New and extended widget tests assert the semantics tree and several keyboard flows at phone and desktop widths derived from `kDesktopLayoutMinWidth`.

**Recommendation:** **Approve.** Automated semantics tests cover the announced structure and keyboard paths. The author has also done an initial manual pass with a text reader, and the list-row and selected-mood announcements are OK.

## Finding counts

| Category                                   | Count |
| ------------------------------------------ | ----: |
| 🔒 Security concerns (immediate attention) |     0 |
| ⚡ Performance issues/optimizations        |     0 |
| 🧹 Code cleanup and maintainability        |     1 |
| 📚 Documentation gaps                      |     0 |
| ✅ Positive feedback                       |     2 |
| 🚨 Critical blockers                       |     0 |
| 💭 Questions for discussion                |     2 |
| **Total**                                  |     5 |

## Findings

### Accessibility alignment with #49

The table below maps each acceptance criterion to what the diff delivers. This is not a separate finding tag; it supports the summary and recommendations.

| #49 criterion | Implementation / tests |
| ------------- | ---------------------- |
| List row announced as one button (title, when, Mood n); digit not repeated | `Semantics` on `_JournalEntryRow` with `button: true`, `excludeSemantics: true`, composite `label`, `onTap`; `_expectListRowButton` on phone and desktop |
| Desktop selected row marked selected; phone rows not; tap opens entry | `selectedId == null ? null : entry.id == selectedId`; existing tap tests retained |
| Detail swatch `Mood n`; when and subject separate; display-only | `Semantics(label: 'Mood ${entry.mood}', excludeSemantics: true)`; `_expectDetailMood` |
| Tab / Shift+Tab into picker; land on selected or mood 1; unselected not tab stops | `FocusTraversalGroup`, roving `_roving`, `skipTraversal: mood != _roving`; `mood_picker_test` Tab/Shift+Tab; `journal_editor_test` Tab from Subject and Shift+Tab from I'm Stuck |
| Arrows wrap; Space selects; tap selects | `Shortcuts` + `_MoveMoodIntent` / `_SelectMoodIntent`; tested in `mood_picker_test` |
| SR: number + Awful/Great; selected mood announced | Option labels `1 Awful` … `5 Great`; `checked` + `inMutuallyExclusiveGroup` on options; semantics test asserts `CheckedState.isTrue` on selected option |
| Focus ring on focused unselected; selection ring on selected | `_focusRing` vs `_selectionRing`; tests assert colors/spreads in light and dark |

### POS

**[POS-001]**

**Issue:** N/A  
**Suggestion:** The PR adds focused helpers (`_expectListRowButton`, `_expectDetailMood`, `pumpBorderedPicker`, `sendTab`) and loops viewports with `kDesktopLayoutMinWidth`-derived widths, which matches project layout conventions and makes regressions on #49 behavior unlikely.  
**Why:** Semantics-level tests catch the exact failure modes described in the issue (split row nodes, bare digit, skipped picker) without relying on golden screenshots.

**[POS-002]**

**Issue:** N/A  
**Suggestion:** Mood picker keyboard behavior deliberately diverges from default `RadioGroup` value-on-arrow semantics by moving only focus on arrows and committing on Space—documented in `PLAN.md` and enforced in tests (`expect(calls, isEmpty)` after arrows).  
**Why:** This matches #49’s “arrows move focus without changing selection” requirement and avoids surprising data loss while exploring options.

### CLN

**[CLN-001]**

**Issue:** `journal_editor_test.dart` covers Tab from Subject into the picker on phone and desktop but does not exercise Shift+Tab from the Journal field (or “I’m Stuck”) back into the picker within the real editor tree.  
**Suggestion:** Add one editor-level test: focus Journal (or the next control after the picker), Shift+Tab, and assert focus returns to the same roving mood option as when Tab entered from Subject.  
**Why:** #49 acceptance text names both Tab and Shift+Tab in the editor context; isolated `mood_picker_test` coverage with sibling `Focus` widgets does not prove traversal order with `LabeledField`, prompt card, and multi-line Journal field.  
**Documentation:** https://www.w3.org/WAI/ARIA/apg/  
**Resolution:** Added an editor test on phone and desktop. Tab from Subject lands on the roving mood, the next Tab lands on I'm Stuck, and Shift+Tab returns to that same mood (mood 1 when none is selected, mood 4 when that mood is selected).

### QST

**[QST-001]**

**Issue:** The PR description’s manual test plan items are still unchecked; widget tests do not validate spoken output on VoiceOver, NVDA, or TalkBack.  
**Suggestion:** Complete the PR checklist with at least one mobile and one desktop screen reader pass before merge, paying attention to list row comma pacing and radio “selected/checked” wording.  
**Why:** Flutter’s semantics flags map to platform roles, but announcement phrasing and grouping can still differ by engine.  
**Resolution:** The author performed initial manual tests with a text reader. The announcements are OK.

**[QST-002]**

**Issue:** #49 says the selected mood is “announced as selected”; options use `checked` and `inMutuallyExclusiveGroup` with `isSelected` left unset (`Tristate.none` in tests), which is the usual radio pattern on Flutter.  
**Suggestion:** Confirm during manual SR testing that the checked option is announced as selected/checked in a way users expect; only add `Semantics.selected` if a target platform mis-announces `checked`.  
**Why:** Avoid duplicating or conflicting radio state flags unless a platform bug requires it.  
**Documentation:** https://www.w3.org/WAI/ARIA/apg/  
**Resolution:** The author performed initial manual tests with a text reader. The selected mood is announced as expected, so `Semantics.selected` stays unset.