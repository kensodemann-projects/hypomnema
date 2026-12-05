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

Read `version: X.Y.Z+N` from that `pubspec.yaml` line. Require the current
branch to be `release/vX.Y.Z` for that same `X.Y.Z`. Stop before a changelog
write, commit, push, or pull request when:

1. The branch is not `release/vX.Y.Z`.
2. `pubspec.yaml` has no uncommitted modification.
3. `git status --porcelain` has any `??` line. Tell the user to `git add` those
   paths or remove them. Ignored `build/` output is not a porcelain line and
   does not stop the skill.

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
files the builds changed. Ignored `build/` output stays uncommitted. If a hook
rejects the commit, fix the failure and create a new commit. Do not amend.

## Push and pull request

Push `release/vX.Y.Z`. When the branch has no upstream, use
`git push -u origin HEAD`. Otherwise use `git push`.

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

Create no tag. Print these commands and state that they run only after the
pull request has merged:

```bash
git checkout main
git pull
git tag vX.Y.Z
git push origin vX.Y.Z
```

Report the pull request URL. When the release is a version bump only, tell the
user that this was determined to be a version bump only release and that they
should merge the pull request only if that is what was intended. A failed push
or `gh pr create` is reported as that error.
