---
name: finish-release
description: >-
  Finish a release after make release by writing CHANGELOG.md, committing,
  pushing, and opening the pull request. Use when the user runs /finish-release
  or asks to finish the release.
---

# Finish release

Finish the release left by `make release` on `release/vX.Y.Z`. This skill owns
the changelog write, the one release commit, the push, and the pull request. Do
not hand those to `/git-commit` or `/create-pull-request`. Do not update git
config. Do not skip hooks. Do not amend. Do not force-push. Do not create a tag.

## Preconditions

From the repository root, gather in parallel:

- `git branch --show-current`
- `git status --porcelain`
- the working-tree `pubspec.yaml` line matching `^version: [0-9]+\.[0-9]+\.[0-9]+\+[0-9]+$`
- `git diff HEAD --name-only -- pubspec.yaml`
- `git log -1 --format=%s`
- `git show --name-only --pretty=format: HEAD`
- `git rev-parse --abbrev-ref --symbolic-full-name @{u}`

`@{u}` fails when `HEAD` has no upstream.

Read `version: X.Y.Z+N` from that `pubspec.yaml` line. Require the current
branch to be `release/vX.Y.Z` for that same `X.Y.Z`.

The release commit means all of these: `git status --porcelain` prints nothing,
`HEAD`'s subject is `release vX.Y.Z`, and that commit lists `pubspec.yaml` and
`CHANGELOG.md`.

Stop before a changelog write, commit, push, or pull request when:

1. The branch is not `release/vX.Y.Z`.
2. `git status --porcelain` has any `??` line. Name those paths and tell the
   user to `git add` them or remove them. Ignored `build/` output is not a
   porcelain line and does not stop the skill.
3. `git status --porcelain` prints nothing and `HEAD` is not the release
   commit. There is nothing to finish.
4. `pubspec.yaml` has no uncommitted modification and `git status --porcelain`
   is not empty. When `HEAD`'s subject is `release vX.Y.Z` and that commit
   lists `pubspec.yaml` and `CHANGELOG.md`, say that commit is in place and
   list the porcelain paths. The manual push commands wait until a later run
   sees a clean tree.

When it is the release commit, skip the changelog write and the commit. If an
open pull request for the branch already exists, follow "Finish by hand" for
an open pull request. Otherwise follow "Finish by hand" for a commit already
made. Then stop. Do not push. Do not create a pull request.

## Changelog summary range

The summary range is commits on `main` only. Commits that exist only on the
release branch stay out of the summary.

Release tags are tags merged into `main` whose names are `v` plus three numeric
components (`vX.Y.Z`). The previous tag is the greatest of those by major,
minor, then patch.

- With no such tag, the range is every commit on `main`.
- Otherwise the range is the commits on `main` after that tag, excluding the
  tagged commit.

When that range is empty, the release is a version bump only. Write its
changelog entry, then commit, push, and open the pull request.

## Write CHANGELOG.md

If `## [X.Y.Z]` is already under `# Changelog` while `pubspec.yaml` differs
from `HEAD`, do not insert another one. Follow "Finish by hand" for a commit
still to make, then stop.

Today's local date is `YYYY-MM-DD`. Build one Keep a Changelog entry for
`X.Y.Z`:

```markdown
## [X.Y.Z] - YYYY-MM-DD

### Added
- ...

### Changed
- ...

### Fixed
- ...
```

Omit a heading that has no lines. Highly related commits in the range become
one bullet. A bullet may summarize a GitHub task when the commits tie to that
task. Added is new work, Changed is a change to existing behavior, and Fixed is
a defect fix.

When the summary range is empty, write this entry instead. It has no sections:

```markdown
## [X.Y.Z] - YYYY-MM-DD

No changes were made. This is a version bump only.
```

Keep a single `# Changelog` heading. If `CHANGELOG.md` is absent, create it
with that heading only. Insert the new entry immediately after `# Changelog`,
above any older version entries. Do not add `CHANGELOG.md` to `pubspec.yaml`
assets. Do not copy it under `android/` or `macos/`.

## Commit

Stage `CHANGELOG.md` and every tracked modification. Leave other untracked
paths unstaged. Make one commit whose message is `release vX.Y.Z`:

```bash
git commit -m "$(cat <<'EOF'
release vX.Y.Z
EOF
)"
```

That commit must contain `pubspec.yaml`, `CHANGELOG.md`, and the other tracked
files the builds changed. Ignored `build/` output stays uncommitted. If the
commit fails, report the error and do not retry. Follow "Finish by hand" for a
commit still to make, then stop. Do not amend.

## Push and pull request

This follows a commit made in this run.

Push `release/vX.Y.Z`. When the branch has no upstream, use
`git push -u origin HEAD`. Otherwise use `git push`.

If the push fails, report the error and do not call `gh pr create`. The commit
stays. Follow "Finish by hand" for a commit already made, then stop.

If an open pull request for the branch already exists, report that URL and do
not create a second one. Otherwise open the pull request:

```bash
gh pr create --base main --head release/vX.Y.Z --title "release vX.Y.Z" --body "$(cat <<'EOF'
## [X.Y.Z] - YYYY-MM-DD

### Added
- ...

### Changed
- ...

### Fixed
- ...
EOF
)"
```

The pull request body is only that version's changelog entry. It has no
`Fixes` line. Omit empty section headings from the body the same way as in
`CHANGELOG.md`.

If `gh pr create` fails, report the error. Follow "Finish by hand" for a push
that already succeeded, then stop.

When the push and the pull request have both succeeded, or an open pull request
was reported, create no tag. Print these commands and state that they run only
after the pull request has merged:

```bash
git checkout main
git pull
git tag vX.Y.Z
git push origin vX.Y.Z
```

Report the pull request URL. When the release is a version bump only, tell the
user that this was determined to be a version bump only release and that they
should merge the pull request only if that is what was intended.

## Finish by hand

Print these commands for the user to run. Do not run them. Do not hand them to
`/git-commit` or `/create-pull-request`. The caller names the case.

The pull request body is the `## [X.Y.Z]` entry copied from `CHANGELOG.md`,
from that heading through the line before the next `## ` heading, or through
the end of the file when there is no later heading. Put that text in the
`gh pr create` command from "Push and pull request".

**Open pull request.** Print its URL. Do not print `gh pr create`.

**Commit already made.** No file cleanup. That commit already contains
`pubspec.yaml` and `CHANGELOG.md`. Leave it. Print the push command and the
`gh pr create` command from "Push and pull request".

**Push already succeeded.** Say that the push succeeded. Print only the
`gh pr create` command from "Push and pull request".

**Commit still to make.** `## [X.Y.Z]` is already in `CHANGELOG.md`. Leave that
entry. Print `git add` for `CHANGELOG.md` and every other tracked modification,
then the commit command from "Commit", then the push command and the
`gh pr create` command from "Push and pull request".

After the case, print the post-merge tag commands from "Push and pull request".
When the copied entry is the version-bump comment, include that section's
version-bump warning.
