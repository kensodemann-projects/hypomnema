# PLAN-61 — Cut a release from main

Issue: [#61](https://github.com/kensodemann-projects/hypomnema/issues/61) (OPEN).

Related to [#59](https://github.com/kensodemann-projects/hypomnema/issues/59).

The Makefile's developer targets do not include a release command. `pubspec.yaml` holds `version: 0.1.0+1`, and no script bumps it, creates `release/vX.Y.Z`, or builds an Android APK and a macOS app from an up-to-date `main`.

**Decisions**

- A failed build leaves the bumped `pubspec.yaml` uncommitted on `release/vX.Y.Z`. The command does not restore that file.
- A successful run also leaves that bump uncommitted. This command does not commit.
- The developer command is `make release`. It runs `scripts/release.sh`.
- `release/vX.Y.Z` already exists when that branch is present locally or as `origin/release/vX.Y.Z`.

**Out of scope**

- Writing `CHANGELOG.md`, and creating the repo-local changelog skill. This command only tells the developer to run that skill.
- Pushing, opening a pull request, or creating a tag.
- Store submission, public distribution, Developer ID, and notarization.
- The signed-out sign-in version line.
- Editing Android or macOS signing. Release builds stay on the debug key in `android/app/build.gradle.kts`, and macOS signing stays as it is.
- A web release build. `make web` stays the development build.
- Firestore data and security rules.

**Version contract**

A bump is required on every release, including the first, so `0.1.0` is never released. From `version: X.Y.Z+N` in `pubspec.yaml`, the new name is `X.Y.Z` below and the new build number is `N+1`. The build number increases by 1 on every release and is never reset.

| Choice | Version | Branch |
| ------ | ------- | ------ |
| patch | `X.Y.(Z+1)+(N+1)` | `release/vX.Y.(Z+1)` |
| minor | `X.(Y+1).0+(N+1)` | `release/vX.(Y+1).0` |
| major | `(X+1).0.0+(N+1)` | `release/v(X+1).0.0` |

From the current `0.1.0+1`: patch is `0.1.1+2` on `release/v0.1.1`, minor is `0.2.0+2` on `release/v0.2.0`, and major is `1.0.0+2` on `release/v1.0.0`.

This command does not create the release commit. The later skill commits `release vX.Y.Z`, using the new version name and no build number.

**File order**

| Order | Step       | Status | Files                              |
| ----- | ---------- | ------ | ---------------------------------- |
| 1     | [STEP-001] | complete | `scripts/release.sh`, then `Makefile` |

**Commit gate** — the human commits. A spot-check does not replace the gate.

```bash
make web
make check
```

Every commit-gate command must succeed with no warning or error before that commit. The one exception is the Firebase CLI notice that another emulator suite is already running for project `kws-hypomnema`. The rules tests start their own emulator on port 8180 while the dev suite stays on port 8080. That notice does not fail the gate.

## [STEP-001] Add the local release command

**Status:** complete

**Acceptance criteria:** `make release` stops with a clear reason and does not change files, branches, or commits when the working tree is dirty, when `main` cannot be updated by a clean fast-forward from `origin/main`, or when `release/vX.Y.Z` already exists. It explains itself and waits for confirmation before it asks for a bump, creates a branch, or builds. A confirmed major, minor, or patch bump follows the version contract, builds an Android APK and a macOS app, and leaves those outputs and the bumped `pubspec.yaml` uncommitted. It creates no commit. Before the install paths, it prints `The version was bumped to vX.Y.Z. The following files have been updated:` and the tracked lines from `git status --porcelain`. When that status includes untracked files, it prints them and says to `git add` them or remove them before running the skill that finishes the release. A failed build leaves the bumped `pubspec.yaml` uncommitted and creates no commit. The command then tells the developer to run the repo-local skill that finishes the release, and it does not push, open a pull request, or create a tag.

**Files**

1. `scripts/release.sh` — the release flow: prechecks, fast-forward, confirmation, bump, branch, builds, and the success messages. No release commit.
2. `Makefile` — a `release` target that runs that script, listed with the other developer commands.

**Change**

Add `scripts/release.sh` as a bash script (`set -euo pipefail`) and a `release` target that runs it from the repository root. Add `release` to `.PHONY`. The script is the only public way to cut a release, through `make release`.

Run the checks in this order:

1. If `git status --porcelain` is non-empty, print that the working tree is dirty and exit non-zero. Do not fetch, switch branches, edit files, or commit.
2. `git fetch origin`. If local `main` is not an ancestor of `origin/main` (it is ahead or the histories have diverged), or either ref is missing, print that `main` cannot be updated by a clean fast-forward from `origin/main` and exit non-zero. Do not change files, branches, or commits. If `main` is behind `origin/main`, fast-forward it before anything else: `git merge --ff-only origin/main` when `main` is checked out, otherwise `git fetch origin main:main`. If `main` already matches `origin/main`, leave it.
3. Print what the command will do, then wait for one confirmation line. The explanation covers: `main` is up to date with `origin/main`; the developer will choose major, minor, or patch; the command will create `release/vX.Y.Z` from `main`, bump `pubspec.yaml`, and build an Android APK and a macOS app; build output stays uncommitted; on success it leaves the version bump uncommitted and does not commit; it does not write `CHANGELOG.md`, push, open a pull request, or create a tag; afterward it tells the developer to run the repo-local skill that finishes the release. Accept `y` or `yes`, case-insensitive. Any other answer, including EOF, prints that it stopped before any bump, branch, or build, and exits 0. Do not undo the fast-forward from step 2.
4. Ask for `major`, `minor`, or `patch`. Accept those words case-insensitively. Any other answer prints the three accepted words and asks again.
5. Read `version: X.Y.Z+N` from `main`'s `pubspec.yaml` (`git show main:pubspec.yaml`), not from the previously checked-out branch. The version line must be `version:` plus three dot-separated integers, a `+`, and an integer build number. If it is not, exit non-zero before creating a branch. Apply the version contract.
6. If `release/vX.Y.Z` exists as a local branch or as `origin/release/vX.Y.Z`, print that and exit non-zero. Do not edit files, create a branch, or commit.
7. `git checkout -b release/vX.Y.Z main`. Replace only the `version:` line in `pubspec.yaml` with the new `version: X.Y.Z+N`.
8. Run `flutter build apk`, then `flutter build macos`. Do not pass a signing override. Do not run `flutter build web`. If either build exits non-zero, print which build failed and that the bumped `pubspec.yaml` was left uncommitted, skip the remaining build, and exit non-zero. Do not commit, do not restore `pubspec.yaml`, and do not switch away from `release/vX.Y.Z`.
9. After both builds succeed, do not commit. Print `The version was bumped to vX.Y.Z. The following files have been updated:` and the tracked lines from `git status --porcelain` (lines that do not start with `??`). When that status includes untracked files, print `The following files are untracked. git add them or remove them before running the skill that finishes the release:` and those `??` lines. Ignored output under `build/` is not listed. Do not exit because of these files. The bumped `pubspec.yaml` stays uncommitted. Do not write `CHANGELOG.md`.
10. Print the install paths `build/app/outputs/flutter-apk/app-release.apk` and `build/macos/Build/Products/Release/hypomnema.app`. Then tell the developer to run the repo-local skill that finishes the release. Do not name a slash command. Do not push, run `gh pr create`, or create a tag.

Do not edit `android/app/build.gradle.kts`, the macOS project, `lib/`, or `CHANGELOG.md`. Android release builds stay on `signingConfigs.getByName("debug")`. macOS release signing stays automatic with `Runner/Release.entitlements`.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error other than the Firebase CLI notice recorded in the commit gate.

**Commit:** the commit-gate commands succeed with no warning or error other than that Firebase CLI notice.
