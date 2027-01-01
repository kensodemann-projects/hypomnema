# Contributing

## Prerequisites

Install the [Flutter SDK](https://docs.flutter.dev/get-started/install). This app requires the Dart SDK constraint in `pubspec.yaml` (`^3.14.4`). CI pins Flutter `3.50.4`, which bundles that Dart SDK. `material_ui` requires Flutter `3.47.0` or newer.

`make test` and `make check` run the Firestore emulator through the Firebase CLI pinned in `test/rules/`. That CLI requires Java 25. CI uses Node 26; `@firebase/rules-unit-testing` 6.0.0 requires Node `>=24.12.0`, and `firebase-admin` 14 requires Node 22 or newer.

Check the toolchain before starting:

```sh
flutter doctor
```

## Dependencies

From the repository root:

```sh
make get
```

## Dev

List devices, then run on one of them:

```sh
make devices
make dev DEVICE=<device>
```

`make dev` with no `DEVICE` is `flutter run`.

Local debug runs on Android, macOS, and Chrome use the Firebase Auth and Firestore emulators. Start them from the repository root before `make dev`:

```sh
make emulators
```

Phone and desktop are both required form factors. Run on a phone (a device or simulator) and on a desktop target before considering a UI change done.

Import UI widgets from `package:material_ui/material_ui.dart`.

## Release

From the repository root, with a clean working tree:

```sh
make release
```

`make release` runs `scripts/release.sh`. It stops when the working tree is dirty, or when `main` cannot be updated by a clean fast-forward from `origin/main`. When `main` can be fast-forwarded, it updates `main` first, then explains itself and waits for confirmation. Declining stops before a bump, branch, or build. The prompts are in `scripts/release.sh`.

Choose major, minor, or patch. Every release bumps the version name and increments the `+` build number in `pubspec.yaml`. The command creates `release/vX.Y.Z` from that `main`, builds an Android APK signed with the debug key, and builds a macOS app. Build output stays uncommitted. On success it leaves the version bump uncommitted and creates no commit. It prints the new version, the tracked files that changed, and any untracked files. `git add` those untracked files or remove them before `/finish-release`. Pushing, a pull request, a tag, and `CHANGELOG.md` stay out of this command. A failed build leaves the version bump uncommitted and creates no commit.

After a successful run, run `/finish-release`. It writes `CHANGELOG.md`, makes one `release vX.Y.Z` commit, pushes, and opens the pull request.

The APK is `build/app/outputs/flutter-apk/app-release.apk`. The macOS app is `build/macos/Build/Products/Release/hypomnema.app`.

## Firestore rules and indexes

`firestore.rules` is the source of truth for security rules on the `(default)` database in project `kws-hypomnema`. `firestore.indexes.json` is the source of truth for composite indexes. `firebase.json` points the emulator and deploy at both files. `make emulators` loads the rules, so a local debug run enforces the same rules as production. The emulator does not enforce composite indexes the way production does; a query can work locally and still need an index in Firebase.

Edit `firestore.rules` and `firestore.indexes.json` in the repository. Do not edit rules or indexes only in the Firebase console. Publishing treats a console edit differently for each:

- **Rules:** `make publish-rules` overwrites the console copy with `firestore.rules`.
- **Indexes:** `make publish-indexes` creates any index in `firestore.indexes.json` that the project does not have. It does not overwrite or silently remove an index that exists only in the console. The Firebase CLI lists those indexes and asks whether to delete them, and the default answer is no. Add an index you want to keep to `firestore.indexes.json`. Answer yes only when the listed indexes are no longer needed.

Publish from the repository root after `firebase login`, with an account that can deploy to `kws-hypomnema`. This uses the same Firebase CLI as `make emulators`:

```sh
make publish-rules
make publish-indexes
```

`make publish-rules` runs `firebase deploy --only firestore:rules --project kws-hypomnema`.

`make publish-indexes` runs `firebase deploy --only firestore:indexes --project kws-hypomnema`. Run it after adding or changing a query that needs a composite index, before a release that uses that query in production.

Tracking entries under `users/{uid}/goals/{goalId}/entries` are listed newest first by `localDateTime`, then `createdAt`. That query is defined in `firestore.indexes.json`.

The rules allow this and nothing else:

- A signed-in person can read and write `users/{their uid}` and every document under it.
- Any signed-in person can read `prompts/{promptId}`. Clients cannot write prompts.
- A signed-out person cannot read or write. Any other path is denied.

## Prompts

`prompts/starting-prompts.json` is the source list. Each object has an `id` such as `prompt-001` and a `text` field. The loader writes that object to `prompts/{id}` as a document whose only field is `text`, replacing that document. Prompt documents whose ids are absent from the file stay in place. Remove one by deleting `prompts/{id}` in the emulator and in production, then exporting the emulator as below.

Clients cannot write prompts. To rebuild the list, or to add or change a prompt, edit the JSON file and load it with the Admin SDK.

`scripts/node_modules` is not committed. Install the loader once from the repository root before the first load or verify:

```sh
npm --prefix scripts ci
```

A local load talks to the Firestore emulator. Start the suite with `make emulators`, which imports `seed-data`, and set `FIRESTORE_EMULATOR_HOST` to its Firestore port (`127.0.0.1:8080`). The loader exits when that variable is unset.

```sh
FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 make load-prompts
FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 make load-prompts-verify
```

Verify reads each id and exits non-zero unless `text` matches the file.

Leave that same suite running and export it so the next `make emulators` imports the updated list. Starting from the current seed keeps the Auth accounts that were imported with it.

```sh
make seed-data
```

If the export reports that it found no running emulators, stop the suite, start it again with `make emulators`, load the prompts, and export again.

Production uses Application Default Credentials for project `kws-hypomnema`. `gcloud auth application-default login` creates those credentials. Unset `FIRESTORE_EMULATOR_HOST` first. The loader exits a production load or verify while that variable is set.

```sh
env -u FIRESTORE_EMULATOR_HOST make load-prompts-production
env -u FIRESTORE_EMULATOR_HOST make load-prompts-verify-production
```

## Firebase on other platforms

Firebase Auth and Firestore are connected for Android, macOS, and web. A Windows, Linux, or iOS build starts without calling Firebase. Adding Firebase on one of those targets takes the registration and app changes below.

| Target | What Firebase needs | What the app needs |
| --- | --- | --- |
| iOS | A separate iOS app in the Firebase console, with the iOS bundle id. The existing macOS registration does not cover it. | `flutterfire configure` for iOS, `GoogleService-Info.plist` in the iOS Runner target, and `Firebase.initializeApp` for iOS. |
| Windows | A Firebase web app. The console has no Windows app type. FlutterFire creates one named like `hypomnema (windows)`. | `flutterfire configure` for Windows, and initialization for Windows. |
| Linux | The same pattern: its own Firebase web app, usually named like `hypomnema (linux)`. | `flutterfire configure` for Linux, and initialization for Linux. |

## Format, analyze, and test

`analysis_options.yaml` includes `package:flutter_lints/flutter.yaml`. Formatting covers `lib/` and `test/`. Before a change is ready:

```sh
make format
make analyze
make test
```

`make check` runs the same formatting check, analyze, and test steps as CI.

## Workflow

Follow the loop in [kensodemann/my-skills](https://github.com/kensodemann/my-skills). Invoke a skill with `/skill-name`, or describe the work and let the agent match the skill.

1. **capture-intent** writes one root `INTENT.md`. That file is a working draft and is not committed. This step does not create the GitHub issue.
2. **create-feature**, **create-task**, or **create-bug** files the issue from that accepted intent, or from a prompt. This repository needs `.github/ISSUE_TEMPLATE/bug.md`, `feature.md`, and `task.md`. If any of the three is missing, the issue skill names the missing files and waits.
   1. A feature must be broken into leaf child tasks with **create-tasks** (`/create-tasks #N`).
   2. A feature is never planned directly.
   3. A task is one unit of work. **create-task** creates it stand-alone unless the human names a parent feature, and a task is never a parent. A stand-alone task may reference a related feature or another task, and that reference is not a parent.
   4. A bug is a stand-alone defect and is never split. It may reference a related feature or task, and it is never a child of that issue. The tree is only a feature and its child tasks.
3. **plan-implementation** writes one root `PLAN.md` for a task or a bug. Each step lists the test files for that change. A feature is refused until **create-tasks** has divided it. Do this on a feature branch, not on `main`.
4. **implement-next-step** carries out the next incomplete step and asks the human to validate it. It marks the step complete only after the human says it is complete. The human commits. When the human says `tests only` or `tests-only`, that step's tests are written and production code stays unchanged. Further changes stay on that step until the human says it is complete.
5. The human opens the pull request.
6. **review-pull-request** writes `REVIEW.md` and does not post on the pull request.
7. The human addresses that feedback with ordinary prompts. No skill owns that turn.

**create-tests** and **update-deps** stay outside that loop. **create-tests** in that repository covers Vitest tests for behavior already in the codebase. This repository's **update-deps** skill lives at `.grok/skills/update-deps`. It takes patch and minor updates for hosted packages in `pubspec.yaml`, a same-major Dart SDK constraint bump, and npm packages in `scripts/` and `test/rules/`. It leaves major upgrades unapplied and writes `update-report.md`.
