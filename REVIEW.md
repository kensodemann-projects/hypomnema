# Review: PR #66 — Add the finish-release skill

## Summary

Reviewed the `/finish-release` skill, the three reminders in `scripts/release.sh`, and the Release section of `CONTRIBUTING.md` against issue #62. The happy path matches the contract: one `release vX.Y.Z` commit, no tag, no `Fixes` line, and a changelog that stays out of the app. Request changes so the uncommitted-`pubspec.yaml` check sees a staged bump, a failed push or pull request can be resumed, and a later release inserts its entry above older ones. QST-001 is complete.

## Finding counts

| Category                                   | Count |
| ------------------------------------------ | ----: |
| 🔒 Security concerns (immediate attention) |     0 |
| ⚡ Performance issues/optimizations        |     0 |
| 🧹 Code cleanup and maintainability        |     3 |
| 📚 Documentation gaps                      |     0 |
| ✅ Positive feedback                       |     2 |
| 🚨 Critical blockers                       |     0 |
| 💭 Questions for discussion                |     1 |
| **Total**                                  |     **6** |

## Findings

### 🧹 Code cleanup and maintainability

[CLN-001]

**Issue:** The uncommitted-`pubspec.yaml` stop uses `git diff --name-only -- pubspec.yaml`. That compares the worktree to the index, so a staged version bump looks like no modification and the skill stops before the changelog, commit, push, and pull request.

**Suggestion:** Decide "uncommitted" against `HEAD`, which still sees a staged bump:

```bash
git diff HEAD --name-only -- pubspec.yaml
```

Stop for a missing modification only when that command prints nothing. ` M`, `M `, and `MM` in `git status --porcelain -- pubspec.yaml` are all uncommitted bumps. After `make release` the bump is unstaged, so the happy path stays the same. A `git add .` while clearing the untracked-file list stages `pubspec.yaml` too, and this check still continues.

**Why:** `scripts/release.sh` tells the developer to `git add` paths before `/finish-release`. Adding those paths with a broad `git add` is a normal way to clear that list. The skill would then refuse the release it was started to finish. The porcelain check for `??` already uses the right status view; the pubspec check should too.

[CLN-002]

**Issue:** Precondition 2 also stops the push and the pull request when `pubspec.yaml` has no uncommitted modification. After the release commit succeeds, a blocked `git push` or a failed `gh pr create` cannot be finished by running `/finish-release` again. The skill only says to report that error.

**Suggestion:** If the branch is `release/vX.Y.Z`, the worktree is clean, and `HEAD`'s subject is `release vX.Y.Z` and contains `pubspec.yaml` and `CHANGELOG.md`, skip the changelog write and the commit. Continue at push and pull request. The existing "open pull request already exists" rule still prevents a second PR. If the worktree is clean and `HEAD` is not that commit, stop because there is nothing to finish.

```bash
git status --porcelain
git log -1 --format=%s
git show --name-only --pretty=format: HEAD
```

**Why:** The commit is the point of no return in the current text. Push approval and `gh pr create` both fail in ordinary use, and the next invocation treats the finished commit as "pubspec was not modified" and stops. A clean release commit is the resume signal; a clean branch that is not that commit still refuses a second changelog.

[CLN-003]

**Issue:** "Insert the new entry immediately after that heading" sits in the paragraph that creates `CHANGELOG.md` when the file is absent. A later release has no stated insertion point, so the new entry can be appended under older versions.

**Suggestion:** State the rule for every run, whether or not the file already exists:

```markdown
Keep a single `# Changelog` heading. If `CHANGELOG.md` is absent, create it
with that heading only. Insert the new entry immediately after `# Changelog`,
above any older version entries. Do not add `CHANGELOG.md` to `pubspec.yaml`
assets. Do not copy it under `android/` or `macos/`.
```

**Why:** The first release creates the file, so it hides this gap. The second release is the one that must keep the newest entry first. One unconditional rule matches the Keep a Changelog entry the skill already builds.

### ✅ Positive feedback

[POS-001]

**Issue:** The handoff from `make release` to the skill matches issue #62, and the script and docs name the same command.

**Suggestion:** Keep this split. `scripts/release.sh` says `Run /finish-release.` in the confirmation list, the untracked-file warning, and the closing reminder. `CONTRIBUTING.md` uses that command in the untracked-file sentence and in the paragraph after a successful run. The skill owns the changelog, the one `release vX.Y.Z` commit, the push, and the pull request. It does not hand those to `/git-commit` or `/create-pull-request`, does not add a `Fixes` line, does not create a tag, and does not package `CHANGELOG.md` into the Android or macOS app.

**Why:** Issue #62's acceptance criteria are the procedure the agent will follow, and the human-facing reminders point at that procedure instead of an unnamed skill.

[POS-002]

**Issue:** The summary range is defined tightly enough to implement the same way on the first release and on later ones.

**Suggestion:** Keep "commits on `main` only," with release-branch-only commits left out. Keep the previous tag as the greatest `vX.Y.Z` tag merged into `main`, compared by major, then minor, then patch. No such tag means every commit on `main`. Otherwise the range starts after that tag and excludes the tagged commit. An empty range is a version bump only: the version heading, the comment that no changes were made, and the usual commit and pull request.

**Why:** That is the issue's rule: the first release summarizes `main`, and later releases start at the previous release tag. Numeric comparison stays stable when a tag name such as `v0.10.0` would sort before `v0.9.0` as text. Grouping highly related commits into one Added, Changed, or Fixed bullet is the same "not one line per commit" rule as the issue.

### 💭 Questions for discussion

[QST-001]

**Status:** complete

**Issue:** An empty summary range stops the skill before the changelog and the commit. `make release` has already created `release/vX.Y.Z`, bumped `pubspec.yaml`, and produced the APK and macOS app. The skill does not say what to do with that branch.

**Suggestion:** Treat an empty range as a version bump only. The entry is the version heading and one comment, with no Added, Changed, or Fixed sections:

```markdown
## [X.Y.Z] - YYYY-MM-DD

No changes were made. This is a version bump only.
```

Commit, push, and open the pull request as usual. Tell the user this was determined to be a version bump only release and that they should merge the pull request only if that is what was intended.

**Why:** `make release` has already started the release. The changelog records that nothing else changed, and the pull request leaves the merge decision with the user.
