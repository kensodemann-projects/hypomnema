# Pull request review: #56 — Show an I'm Stuck prompt while writing

**PR:** https://github.com/kensodemann-projects/hypomnema/pull/56  
**Base:** `main` · **Head:** `39-show-an-im-stuck-prompt-while-writing`  
**Reviewed:** resulting squash diff (29 files, +3573 / −18), not commit history.

## Summary

This change adds end-to-end “I’m Stuck” prompting in the journal editor: Firestore-backed prompt list, per-visit caching, random rotation without persisting the prompt on save, emulator seed data, an admin loader with verify targets, and strong widget/unit/rules coverage. The architecture (repository at the data layer, pure `choosePrompt`, `loadPrompts` and `Random` injection in the editor) fits the project layout and is easy to test.

**Recommendation: request changes** — the implementation looks merge-ready on its merits, but GitHub state needs to be cleared before landing this again. PR #55 is already **merged** while `main` still points at the pre-feature commit, and #56 is a second open PR for the same branch. Resolve that mismatch, then merge one PR (or re-point `main` if the earlier squash did not update the default branch). CI for #56 was still pending at review time.

Notable themes: thorough edge-case tests for loading and snackbar behavior; prompt security rules already on `main` with new rules tests; large `scripts/package-lock.json` and binary seed export are intentional for reproducible ops.

## Finding counts

| Category                                   | Count |
| ------------------------------------------ | ----: |
| 🔒 Security concerns (immediate attention) |     0 |
| ⚡ Performance issues/optimizations        |     1 |
| 🧹 Code cleanup and maintainability        |     1 |
| 📚 Documentation gaps                      |     1 |
| ✅ Positive feedback                       |     3 |
| 🚨 Critical blockers                       |     1 |
| 💭 Questions for discussion                |     1 |
| **Total**                                  |     8 |

## Findings

### 🔒 Security concerns (immediate attention)

_(none)_

### ⚡ Performance issues/optimizations

**[PERF-001]** — **Won't do**

**Issue:** `FirestorePromptRepository.load()` issues a full collection `get()` on the first “I’m Stuck” tap for each editor visit.

**Disposition:** Intentional. The `prompts` collection is fixed (not user-editable) and is not expected to grow. Loading at app or screen startup would waste reads because “I’m Stuck” is infrequent. Prompts are cached for the life of the open editor visit so repeated taps (the common case when the user wants another prompt) do not hit Firestore again.

### 🧹 Code cleanup and maintainability

**[CLN-001]**

**Issue:** `make load-prompts` and related targets run `node scripts/load-prompts.mjs` but nothing in the Makefile or diff installs `scripts/node_modules` (only `scripts/package-lock.json` is added).

**Suggestion:** Add a one-line prerequisite target, for example `npm --prefix scripts ci`, wired into `load-prompts` / `load-prompts-verify`, or document the install step next to the new targets.

**Why:** Avoids a confusing first-run failure when `firebase-admin` is missing locally.

### 📚 Documentation gaps

**[DOC-001]**

**Issue:** New Makefile targets (`load-prompts`, `load-prompts-production`, `load-prompts-verify`, `load-prompts-verify-production`) assume Application Default Credentials for production and `FIRESTORE_EMULATOR_HOST` for emulator loads, but the PR does not surface that in repo-facing docs.

**Suggestion:** Add a short comment block above those Makefile targets or a note in existing contributor docs listing emulator host, `gcloud auth application-default login` for production verify/write, and the guardrails already implemented in `load-prompts.mjs`.

**Why:** Operational scripts fail in opaque ways when env setup is tribal knowledge.

### ✅ Positive feedback

**[POS-001]**

**Issue:** _(n/a — strength)_

**Suggestion:** `choosePrompt` as a pure domain function with injectable `nextIndex` keeps rotation logic out of the widget and is covered by focused unit tests.

**Why:** This matches feature-first layering and makes behavior predictable without pumping the full editor.

**[POS-002]**

**Issue:** _(n/a — strength)_

**Suggestion:** `journal_editor_test.dart` exercises load errors, empty lists, in-flight double-tap, single-prompt exhaustion, persistence across save, and reload on a new editor visit.

**Why:** These are the failure modes users will hit in production; covering them reduces regression risk on a UX-sensitive flow.

**[POS-003]**

**Issue:** _(n/a — strength)_

**Suggestion:** `load-prompts.mjs` refuses `--production` when `FIRESTORE_EMULATOR_HOST` is set and requires the emulator host for non-production runs.

**Why:** Prevents accidental production writes from a local shell with emulator env still exported.

### 🚨 Critical blockers

**[BLK-001]**

**Issue:** PR #55 is marked **MERGED** (squash commit `e5552af`) but the default branch `main` on GitHub still resolves to `1e4cdb1` without the feature files. PR #56 is **OPEN** with the same head branch and the full feature diff against that older `main`.

**Suggestion:** Before merging #56, confirm with `gh pr view 55` and the `main` ref on GitHub: either fast-forward or reset `main` to include the #55 squash commit, or close #56 if #55’s merge only needs a default-branch update. Avoid landing the same squash twice.

**Why:** Duplicate merges or a stranded merge commit create confusion for contributors and CI baseline.

### 💭 Questions for discussion

**[QST-001]**

**Issue:** Prompt list failure and empty-list paths both show the same snackbar copy (“The prompts could not be loaded.”) even when the load succeeded but no alternate prompt exists (e.g. only one prompt in the catalog).

**Suggestion:** Keep a single message if product copy should stay simple; otherwise distinguish “could not load” from “no other prompts available” for supportability.

**Why:** Aligns user-visible text with the actual failure mode if support questions arise later.