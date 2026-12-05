# PLAN-62 — Write the release changelog

Issue: [#62](https://github.com/kensodemann-projects/hypomnema/issues/62) (OPEN). Related to [#59](https://github.com/kensodemann-projects/hypomnema/issues/59).

`make release` runs `scripts/release.sh`. On success that script leaves the bumped `pubspec.yaml` uncommitted on `release/vX.Y.Z`, leaves ignored `build/` output uncommitted, and prints a reminder to run the repo-local skill that finishes the release. It does not write `CHANGELOG.md`, commit, push, open a pull request, or create a tag. `CONTRIBUTING.md` describes that same handoff and does not name a command. The repository has no `CHANGELOG.md` and no `.grok/skills/` skill. `pubspec.yaml` lists no Flutter assets, so a root changelog is not packaged into the Android or macOS build.

## Decisions

- The skill is `.grok/skills/finish-release/SKILL.md`, invoked as `/finish-release`.
- A changelog entry is Keep a Changelog: `## [X.Y.Z] - YYYY-MM-DD`, then `### Added`, `### Changed`, and `### Fixed`. Omit a heading that has no lines. The newest release is first. Added is new work, Changed is a change to existing behavior, and Fixed is a defect fix.
- The pull request title is `release vX.Y.Z`. The body is that version's changelog entry. The body has no `Fixes` line.
- `scripts/release.sh` and `CONTRIBUTING.md` name `/finish-release`.

## Out of scope

- Running `/finish-release` or writing a version entry into `CHANGELOG.md` on this branch.
- Changing `scripts/release.sh` so that `make release` commits, pushes, tags, or writes `CHANGELOG.md`.
- The sign-in version label.
- Adding `CHANGELOG.md` as a Flutter asset or copying it under `android/` or `macos/`.
- A new test suite. This area has none, and the issue does not ask for tests.

## Contract

`/finish-release` writes this entry at the top of the root `CHANGELOG.md`, under a single `# Changelog` heading. `YYYY-MM-DD` is the local date when the skill runs. Empty sections are absent.

```markdown
## [X.Y.Z] - YYYY-MM-DD

### Added
- ...

### Changed
- ...

### Fixed
- ...
```

The one commit message is `release vX.Y.Z`. The pull request title is `release vX.Y.Z`, and its body is that entry. After the pull request is open, the skill prints these commands and states that they run only after the pull request has merged:

```bash
git checkout main
git pull
git tag vX.Y.Z
git push origin vX.Y.Z
```

## File order

| Order | Step       | Status | Files                                                                                      |
| ----- | ---------- | ------ | ------------------------------------------------------------------------------------------ |
| 1     | [STEP-001] | complete | `.grok/skills/finish-release/SKILL.md`, then `scripts/release.sh`, then `CONTRIBUTING.md` |

## Commit gate

The human commits. A spot-check does not replace the gate.

```bash
make web
make check
```

Every commit-gate command must succeed with no warning or error before that commit. The one allowed warning is the Firebase CLI notice that another emulator suite is already running for project `kws-hypomnema`. The rules tests start their own emulator on port 8180 while the dev suite stays on port 8080. That notice does not fail the gate.

## [STEP-001] Add the finish-release skill

**Status:** complete

**Acceptance criteria:** `/finish-release` is a project skill that, on `release/vX.Y.Z` after `make release`, writes the contract entry, makes one `release vX.Y.Z` commit of `pubspec.yaml`, `CHANGELOG.md`, and the other tracked build changes, refuses unexpected untracked files before that commit, pushes the branch, and opens a pull request into `main` whose title and body match the contract. It creates no tag and prints the post-merge tag commands. `make release` and `CONTRIBUTING.md` tell the developer to run `/finish-release`. The changelog stays a root repository file.

**Files**

1. `.grok/skills/finish-release/SKILL.md` — new project skill the agent follows when the user runs `/finish-release` or asks to finish the release.
2. `scripts/release.sh` — the three reminders that currently say to run the unnamed skill name `/finish-release` instead.
3. `CONTRIBUTING.md` — the Release section names `/finish-release` in the untracked-file sentence and in the sentence that follows a successful `make release`.

**Change**

Create `.grok/skills/finish-release/SKILL.md` with `name: finish-release` and a description that says it finishes a release after `make release` by writing `CHANGELOG.md`, committing, pushing, and opening the pull request, and that it runs for `/finish-release`. The skill owns that commit, push, and pull request. It does not hand them to `/git-commit` or `/create-pull-request`. It does not change git config, skip hooks, amend, or force-push.

The skill reads the working-tree `pubspec.yaml` line `version: X.Y.Z+N` and requires the current branch to be `release/vX.Y.Z`. Any other branch stops it before a changelog write, commit, push, or pull request. It also stops before those actions when `pubspec.yaml` has no uncommitted modification, and when `git status --porcelain` has any `??` line. Ignored `build/` output is not a porcelain line and does not stop it. The stop for untracked files tells the user to `git add` those paths or remove them.

The summary range is commits on `main`. Tags merged into `main` whose names are `v` plus three numeric components are release tags. The previous tag is the greatest of those by major, minor, then patch. With no such tag, the range is every commit on `main`. Otherwise it is the commits on `main` after that tag, excluding the tagged commit. Commits that exist only on the release branch stay out of the summary. Highly related commits in that range become one bullet. A bullet may summarize a GitHub task when the commits tie to that task. Added is new work, Changed is a change to existing behavior, and Fixed is a defect fix. When the range is empty, the release is a version bump only: the entry is the version heading and the comment `No changes were made. This is a version bump only.`, with no sections. The skill still commits, pushes, and opens the pull request, then tells the user this was determined to be a version bump only release and that they should merge only if that is what was intended.

The skill creates root `CHANGELOG.md` with `# Changelog` when the file is absent, and inserts the contract entry immediately after that heading. It does not add the file to `pubspec.yaml` assets and does not copy it under `android/` or `macos/`.

It then stages `CHANGELOG.md` and every tracked modification, leaves other untracked paths unstaged, and makes one commit whose message is `release vX.Y.Z`. That commit contains `pubspec.yaml`, `CHANGELOG.md`, and the other tracked files the builds changed. Ignored `build/` output stays uncommitted.

It pushes `release/vX.Y.Z`, using `git push -u origin HEAD` when the branch has no upstream. It opens the pull request with `gh pr create --base main --head release/vX.Y.Z`, title `release vX.Y.Z`, and a body that is only that version's changelog entry. When an open pull request for the branch already exists, it reports that URL and does not create a second one. It creates no tag. It prints the contract commands and states that they run only after the pull request has merged, then reports the pull request URL. A failed push or `gh pr create` is reported as that error.

In `scripts/release.sh`, the confirmation list ends that item with `Afterward, run /finish-release.` The untracked-file line says to `git add` them or remove them before running `/finish-release`. The closing reminder is `Run /finish-release.`

In `CONTRIBUTING.md`, the Release section says to `git add` untracked files or remove them before `/finish-release`, and the following paragraph starts `After a successful run, run /finish-release.` The rest of that paragraph still says the skill writes `CHANGELOG.md`, makes one `release vX.Y.Z` commit, pushes, and opens the pull request.

**Done when:** the acceptance criteria hold, and `make web` and `make check` succeed with no warning or error other than the Firebase CLI notice allowed in the commit gate.

**Commit:** `make web` and `make check` succeed with no warning or error other than that Firebase CLI notice.
