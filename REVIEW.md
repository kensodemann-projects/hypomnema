# PR #54 — Make a journal entry private or public

Reviewed diff: `main...38-make-a-journal-entry-private-or-public` (excluding root `PLAN.md`, which does not land on merge).

## Summary

This change wires the existing `private` field through list rows, detail cover/reveal, detail privacy actions, and the editor switch, with shared helpers for edit gating and reveal state on phone and desktop. The behavior is exercised end-to-end in widget tests (cover, reveal, hide, navigation, toggles, editor submission, failure snackbar, and theme assertions). CI `format_analyze_test` passes on the PR.

**Recommendation:** Approve. Remaining notes are maintainability and product-clarity items, not merge blockers.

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

### 🔒 Security concerns (immediate attention)

*(none)*

### ⚡ Performance issues/optimizations

*(none)*

[PERF-001] **Resolved** — `JournalEntryDetail` builds body paragraphs only via `_paragraphColumn` on revealed or public paths; the covered branch does not allocate paragraph widgets.

### 🧹 Code cleanup and maintainability

[CLN-001] **Won't do** — Cover/reveal and editor support strings stay duplicated in tests on purpose so a production copy change fails the test instead of tracking a shared import.

[CLN-002]

**Issue:** `DashedRoundedBorderPainter` is a public top-level class in `journal_entry_detail.dart` primarily to support widget tests that introspect `CustomPaint`.

**Suggestion:** Keep the painter private and assert cover styling through keys, colors, and descendant finders (as most other UI tests do), or move the painter to `lib/shared/ui/` if it is intentionally reusable.

**Why:** Limits the public surface of the detail module and avoids coupling tests to painting internals.

[CLN-003]

**Issue:** `_toggleEntryPrivacy` has no in-flight guard; rapid taps on `journal-privacy` can enqueue multiple `repository.update` calls before the first completes.

**Suggestion:** Track a local `_privacyUpdating` flag on the screen states (or disable the button until the `Future` completes), mirroring the editor’s `_saving` pattern.

**Why:** Prevents duplicate writes and inconsistent UI if the user double-taps or the network is slow.

### 📚 Documentation gaps

*(none)*

### ✅ Positive feedback

[POS-001]

**Issue:** *(n/a)*

**Suggestion:** `_nextContentRevealed` and `_showJournalEdit` centralize reveal and edit rules for both shells instead of duplicating conditions in phone and desktop trees.

**Why:** Matches the project’s “one layer of decision in one place” responsive guidance and makes the privacy rules easy to reason about.

[POS-002]

**Issue:** *(n/a)*

**Suggestion:** Private list rows use a dedicated `_rowTitle` helper with consistent `onSurfaceVariant` treatment when selected on desktop.

**Why:** Clear separation from public subject styling and aligned with the text-role constraints in the feature spec.

[POS-003]

**Issue:** *(n/a)*

**Suggestion:** Widget tests cover phone and desktop, light and dark, failure paths (`updateError`), edit gating with Show Content, and privacy toggles inside and past the 24-hour window.

**Why:** Strong regression net for a stateful UX (reveal is session-only; flag is persisted).

### 🚨 Critical blockers

*(none)*

### 💭 Questions for discussion

*(none)*

[QST-001] **Resolved** — Desktop `_revealSentence` no longer leads with ` · `; the banner second line reads `Showing private content for this viewing`, matching the stacked layout.