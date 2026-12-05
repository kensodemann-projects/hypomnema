# Review: PR #65 — Add a local release command from main

## Summary

Reviewed the `main...61-cut-a-release-from-main` diff for PR #65: `scripts/release.sh`, the Makefile `release` target, the Android Gradle and Kotlin pins, the new product flavors, and the macOS signing and SwiftPM pin updates. Root `PLAN.md` is ignored. **Request changes.** The release script follows the version and safety contract in issue #61. The empty Android flavors break unflavored Android runs, including `make dev`, and the Gradle pins, daemon JVM file, and shared Apple team id should be settled before merge.

## Finding counts

| Category                                   | Count |
| ------------------------------------------ | ----: |
| 🔒 Security concerns (immediate attention) |     0 |
| ⚡ Performance issues/optimizations        |     0 |
| 🧹 Code cleanup and maintainability        |     2 |
| 📚 Documentation gaps                      |     1 |
| ✅ Positive feedback                       |     2 |
| 🚨 Critical blockers                       |     1 |
| 💭 Questions for discussion                |     2 |
| **Total**                                  |     8 |

## Findings

### 🧹 Code cleanup and maintainability

[CLN-001]

**Issue:** `android/gradle/gradle-daemon-jvm.properties` is generated `updateDaemonJvm` output. It pins the Gradle daemon to JDK 25 and to foojay disco redirect URLs. The app still compiles with JVM 17. CI installs Temurin 21 and does not build the Android app, so this file is invisible to current checks.

**Suggestion:** Leave this file out unless a release build fails without it. If Gradle 9.9 on this machine truly needs a JDK 25 daemon, keep the file and say in `CONTRIBUTING.md` that the first Android build downloads that JDK.

**Why:** A generated toolchain pin changes every Android build on every machine, and the disco ids go stale. This PR already pins the wrapper, Android Gradle Plugin, and Kotlin in files that are meant to be edited by hand.

[CLN-002]

**Issue:** After both builds exit 0, the script commits with `git commit -- pubspec.yaml`. A macOS build can still modify tracked files that are not under `build/`, including the two `Package.resolved` files this PR starts tracking and `project.pbxproj`. Those edits stay unstaged, the script still prints success, and `release/vX.Y.Z` is left dirty.

**Suggestion:** Fail the release when the build dirties anything except `pubspec.yaml`. Ignored output under `build/` does not show up in this check.

```bash
other="$(git status --porcelain --untracked-files=no | grep -v '^.. pubspec.yaml$' || true)"
if [[ -n "$other" ]]; then
  echo "Build changed tracked files other than pubspec.yaml; the version bump was left uncommitted."
  printf '%s\n' "$other"
  exit 1
fi
git commit -m "release v${version_name}" -- pubspec.yaml
```

**Why:** A successful run is supposed to commit only the version bump. Stopping here keeps a SwiftPM pin update from looking like a finished release.

### 📚 Documentation gaps

[DOC-001]

**Issue:** `CONTRIBUTING.md` documents `make get`, `make dev`, and `make emulators`. `make release` fast-forwards `main`, creates `release/vX.Y.Z`, builds, and commits. The contributor guide does not mention that command.

**Suggestion:** Add a short Release section: clean tree, confirmation, major/minor/patch, debug-signed APK, macOS app, commit of `pubspec.yaml` only, no push and no tag, then the repo-local changelog skill. Point at `scripts/release.sh` for the prompts.

**Why:** The in-script prompt appears only after `main` may already have been fast-forwarded. The other developer commands are explained before they run.

### ✅ Positive feedback

[POS-001]

**Suggestion:** `scripts/release.sh` follows the release contract. It refuses a dirty tree and a `main` that cannot fast-forward from `origin/main`, updates `main` with `--ff-only` or `git fetch origin main:main`, and reads the version from `main:pubspec.yaml` before creating `release/vX.Y.Z`. Patch, minor, and major each increment the `+` build number. A patch from `0.1.0+1` becomes `0.1.1+2`. The `=~` pattern is unquoted, so the capture still works on macOS Bash 3.2, and `BASH_REMATCH` is read only after that test succeeds. The Flutter builds get no signing override. The commit path is only `pubspec.yaml`. A failed build exits before that commit and says the bump was left uncommitted.

**Why:** The steps that move refs are gated, and the version math is the behavior issue #61 specifies.

[POS-002]

**Suggestion:** The macOS change commits both identical `Package.resolved` files (the workspace copy and the xcodeproj copy) and keeps the `project.pbxproj` edit to the Swift package comment, `objectVersion`, and the signing settings used for a local automatic-signing build.

**Why:** The next macOS release build can reuse the Firebase and Google Swift package pins, and the Xcode diff stays reviewable.

### 🚨 Critical blockers

[BLK-001]

**Issue:** `android/app/build.gradle.kts` adds a `default` flavor dimension with empty `staging` and `production` flavors. They share `applicationId`, resources, and the single Firebase client. With those flavors present, Gradle no longer offers `assembleDebug` or `assembleRelease`. Flutter then stops an Android run or APK build that omits `--flavor` and tells you to pick `staging` or `production`. `make dev` is `flutter run` with no flavor. That target also runs macOS and Chrome, and those targets reject `--flavor` because they have no custom schemes. `scripts/release.sh` is the only caller that passes `--flavor production`.

**Suggestion:** Remove `flavorDimensions` and `productFlavors`. Build the unflavored release APK and report that path:

```bash
flutter build apk
```

```text
build/app/outputs/flutter-apk/app-release.apk
```

Keep `applicationId` as `com.kensodemann.hypomnema`. The checked-in `google-services.json` lists that package only.

**Why:** Issue #61 asks for an installable APK that stays on the existing debug release signing config. Empty flavors do not change that artifact. They do break the Android path of the documented dev command, and a flavor flag cannot be added to `make dev` for every device because macOS and Chrome reject it.

### 💭 Questions for discussion

[QST-001]

**Issue:** The wrapper is Gradle `9.9.3` and `com.android.application` is `9.5.3`. Flutter 3.50.1 on this machine still templates Gradle `9.5.0` and Android Gradle Plugin `9.3.1`, and `maxKnownAndSupportedAgpVersion` in that SDK's `gradle_utils.dart` is `9.4`. Kotlin `2.4.20` matches the same template. CI still installs Flutter `3.47.9` and never builds Android, so this pull request does not show whether that older Flutter can configure the new wrapper.

**Suggestion:** Confirm `9.9.3` and `9.5.3` are the minimum the local APK build required. If Gradle `9.5.0` and an Android Gradle Plugin in the 9.3–9.4 range already produce the APK, those pins sit inside the range this Flutter SDK describes.

**Why:** A wrapper ahead of the Flutter version that last configured the project is what makes the next Android build fail on another machine or after a Flutter upgrade. CI will stay green until a job actually builds the app.

[QST-002]

**Issue:** The macOS Runner Debug, Profile, and Release configurations now set `DEVELOPMENT_TEAM = 4QUXL536G2` and `CODE_SIGN_IDENTITY[sdk=macosx*] = Apple Development`. Issue #61 says macOS signing stays as it is today, and that Developer ID and notarization are out of scope. With this change, every macOS build, including `make dev` on macOS, requests that team.

**Suggestion:** If that team is required for the local installable build, treat it as a shared project setting and note it next to the release command. If it is only this Mac's automatic-signing choice, keep it in local Xcode user data or a gitignored `xcconfig` so a fresh checkout does not require team `4QUXL536G2`.

**Why:** A team id is public, and once it is in `project.pbxproj` it is part of every clone's macOS build, including day-to-day `make dev`.
