# Pull request review

## Summary

Reviewed the resulting diff of [PR 100](https://github.com/kensodemann-projects/hypomnema/pull/100) against `main`: hosted Flutter packages, the Dart SDK constraint, npm packages for the prompt loader and Firestore rules tests, CI toolchain pins, the new project `update-deps` skill, and `HIGH_LEVEL_PLAN.md` status updates. Local `make web` and `make check` succeeded, the prompt loader verified 100 prompts against the Firestore emulator, and GitHub CI `format_analyze_test` passed with Flutter 3.50.4 and Java 25. The dependency and toolchain changes themselves look coherent. [DOC-001] is resolved: `update-report.md` is a transient skill artifact and has been removed from the branch. Request changes remains for [DOC-002]: `CONTRIBUTING.md` still omits the Java 25 and Flutter 3.50.4 requirements that `make check` now needs.

## Finding counts

| Category                                   | Count |
| ------------------------------------------ | ----: |
| 🔒 Security concerns (immediate attention) |     0 |
| ⚡ Performance issues/optimizations        |     0 |
| 🧹 Code cleanup and maintainability        |     0 |
| 📚 Documentation gaps                      |     2 |
| ✅ Positive feedback                       |     4 |
| 🚨 Critical blockers                       |     0 |
| 💭 Questions for discussion                |     2 |
| **Total**                                  |     8 |

## Findings

### [DOC-001]

**Status:** Resolved. `update-report.md` is transient and should not have been left in the pull request. It has been removed from the branch.

**Issue:** `update-report.md` does not describe the tree this pull request would merge. The report says `firebase_auth` 7.2.0 was rolled back to 7.1.0, `firebase-tools` moved only to 15.40.0, and `firebase-admin` 14.7.0, `firebase` 13.5.1, `@firebase/rules-unit-testing` 6.0.0, and `firebase-tools` 16.0.1 were not upgraded. It also says CI still sets up Java 21. The manifests, lockfiles, and workflow on this branch show the opposite: `firebase_auth` 7.2.0 with `firebase_auth_platform_interface` 9.3.0, those Firebase majors applied, and CI on Java 25.

**Suggestion:** Rewrite `update-report.md` so it matches the resulting manifests, or leave the file out of the pull request if it is only a working artifact from the first `/update-deps` run. A matching report would record the applied majors, drop `[ISS-001]`, and replace the “not upgraded” breaking-change sections with the versions that actually landed.

**Why:** The merge skill removes `PLAN.md` and `REVIEW.md`, not `update-report.md`. A stale report on `main` would mislead the next dependency update and anyone using the file as the record of what this change did.

### [DOC-002]

**Issue:** `CONTRIBUTING.md` now names the Dart constraint `^3.14.4`, but the prerequisites still stop at installing Flutter and checking `flutter doctor`. After this change, `pubspec.yaml` needs Dart 3.14.4, which CI gets from Flutter 3.50.4. Flutter 3.50.2 bundled Dart 3.14.2. `make test` and `make check` also start the Firestore emulator through `firebase-tools` 16.0.1, which requires Java 25. The contributing guide never mentions Java, Node, or that emulator requirement.

**Suggestion:** Extend the prerequisites so a local `make check` can succeed from the docs alone. For example:

```markdown
Install the [Flutter SDK](https://docs.flutter.dev/get-started/install). This app requires the Dart SDK constraint in `pubspec.yaml` (`^3.14.4`). CI pins Flutter `3.50.4`, which bundles that Dart SDK. `material_ui` requires Flutter `3.47.0` or newer.

`make test` and `make check` run the Firestore emulator through the Firebase CLI pinned in `test/rules/`. That CLI requires Java 25. CI uses Node 26; `@firebase/rules-unit-testing` 6.0.0 requires Node `>=24.12.0`, and `firebase-admin` 14 requires Node 22 or newer.
```

**Why:** The Dart constraint bump and the `firebase-tools` 16 upgrade change the local toolchain. Without those notes, a contributor can follow `CONTRIBUTING.md` and still fail `flutter pub get` or `make check`.

**Documentation:** [Firebase CLI 16.0.0 release notes](https://github.com/firebase/firebase-tools/releases/tag/v16.0.0)

### [POS-001]

**Issue:** The Dart, Flutter, and Java pins have to move together for this update.

**Suggestion:** Keeping CI on Flutter `3.50.4` and Java `25`, and raising `environment.sdk` to `^3.14.4`, matches the new Dart constraint and the `firebase-tools` 16 emulator requirement. The workflow comment was updated with those versions.

**Why:** Flutter 3.50.2 could not satisfy `^3.14.4`, and Java 21 cannot run the Firestore emulator from Firebase CLI 16. The coordinated pin is what makes the rest of the upgrade viable.

### [POS-002]

**Issue:** The Firebase majors were taken as a set, including the peer and runtime requirements that the first report had flagged.

**Suggestion:** `@firebase/rules-unit-testing` 6.0.0 landed with `firebase` 13.5.1, `firebase-tools` 16.0.1 landed with CI Java 25, and `firebase-admin` 14.7.0 landed while `scripts/load-prompts.mjs` already used the modular `firebase-admin/app` and `firebase-admin/firestore` entry points. `firebase_auth` 7.2.0 is locked with `firebase_auth_platform_interface` 9.3.0, which defines `persistWebEmulatorOrigin`.

**Why:** Those combinations are what the earlier breaking-change notes said this project would need. Taking only one package from each pair would have left install or emulator failures.

### [POS-003]

**Issue:** The resulting lockfiles match the manifests, and the direct packages are current.

**Suggestion:** `pubspec.lock`, `scripts/package-lock.json`, and `test/rules/package-lock.json` resolve the versions written in the manifests. `flutter pub outdated` shows no outdated direct packages, and `npm outdated` is empty in both `scripts/` and `test/rules/`. Local `make web`, `make check`, rules tests, and prompt-loader verify all succeeded, and CI passed.

**Why:** A dependency pull request is only as good as the resolved tree and the gate that proves it. This branch has both.

### [POS-004]

**Issue:** The repository now has its own dependency-update skill instead of pointing at the generic npm/pnpm skill.

**Suggestion:** `.grok/skills/update-deps/SKILL.md` covers `pubspec.yaml`, `scripts/package.json`, and `test/rules/package.json`, and `CONTRIBUTING.md` now points at that path and describes the patch/minor policy.

**Why:** Future `/update-deps` runs can follow this Flutter tree, including the prompt loader and rules tests, without treating the app as a generic Node project.

### [QST-001]

**Status:** Answered. The report is a transient working file and should stay out of the pull request.

**Issue:** `update-report.md` is new on this branch and was not on `main`. The skill writes that file at the repository root and overwrites it on the next run.

**Suggestion:** Decide whether the report is a committed record of the update or a working file that should stay untracked. If it stays committed, it needs to match the merged tree, as in [DOC-001].

**Why:** The next `/update-deps` run will overwrite the file either way. Committing it only helps if the contents stay true after merge.

### [QST-002]

**Issue:** `make test` uses the Firebase CLI pinned in `test/rules/`, which is now 16.0.1 and needs Java 25. `make emulators`, `make seed-data`, and `make publish-rules` still call a global `firebase` command.

**Suggestion:** Confirm whether local emulator and deploy work should keep using a separately installed CLI, or whether those Make targets should use the pinned `test/rules` binary the same way `make test` does.

**Why:** After this pull request, a global CLI on 15.x can still start emulators on older Java, while `make check` requires the pinned 16.x CLI and Java 25. That split was already present; the Java floor makes it easier to hit.
