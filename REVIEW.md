# Review: PR #64 — Show the version on the sign-in screen

## Summary

Reviewed the resulting diff against `main` for the sign-in release label (formatter, startup wiring, login placement, and tests). The change matches the issue: a `v` prefix with no build number, shown between the title and the quote on the signed-out screen only. `flutter test` passed for `test/core/utils/release_version_test.dart`, `test/features/auth/ui/login_screen_test.dart`, and `test/app/app_test.dart`. Recommendation: **approve**. PERF-001 and CLN-001 are complete. `main` overlaps the version read with Firebase startup, and an empty platform version omits the sign-in line instead of showing `v`.

## Finding counts

| Category                                   | Count |
| ------------------------------------------ | ----: |
| 🔒 Security concerns (immediate attention) |     0 |
| ⚡ Performance issues/optimizations        |     1 |
| 🧹 Code cleanup and maintainability        |     1 |
| 📚 Documentation gaps                      |     0 |
| ✅ Positive feedback                       |     2 |
| 🚨 Critical blockers                       |     0 |
| 💭 Questions for discussion                |     0 |
| **Total**                                  |     **4** |

## Findings

### ⚡ Performance issues/optimizations

[PERF-001]

**Status:** complete

**Issue:** `main` waited for `PackageInfo.fromPlatform()` before it started Firebase, so the two waits were stacked.

**Suggestion:** `lib/main.dart` now calls `PackageInfo.fromPlatform()`, holds that `Future` while Firebase and the debug emulator setup run, and awaits it just before `runApp`. That handles the stacked waits. `runApp` still waits until both have finished. The time saved is the shorter wait.

**Why:** `PackageInfo.fromPlatform()` is `async` and reaches a real await before the `Future` it returns settles: `version.json` on web, and a method-channel `getAll` on Android and macOS. The version read is already in flight during the Firebase await. A missing `version.json` does not throw; the plugin returns an empty version.

### 🧹 Code cleanup and maintainability

[CLN-001]

**Status:** complete

**Issue:** `releaseVersionLabel` turned an empty string into `v`, and both sign-in layouts always built the version line, so a missing platform version showed a lone `v` between the title and the quote.

**Suggestion:** `releaseVersionLabel('')` now returns `''`. `_versionLine` keeps a single title-to-quote gap when the label is empty, and inserts the label between two gaps when it is not. The phone uses a gap of 10, centered `labelSmall` in `onSurfaceVariant`. The desktop brand panel uses a gap of 12 and white at 85% opacity. The empty-string unit test and the phone/desktop widget test that `login-version` is absent both passed.

**Why:** A missing version no longer looks like a release name, and the title and quote keep their original spacing. The shared helper keeps the two layouts on the same rule.

### ✅ Positive feedback

[POS-001]

**Issue:** The signed-in shell must not show a release label, and the login screen must not read the package itself.

**Suggestion:** `main` formats `PackageInfo.version` once. `MainApp` takes a required `versionLabel` and passes it only into `LoginScreen`. `Shell` is unchanged. Widget tests pass `v0.1.1` directly, so the screen stays free of `package_info_plus`. The committed macOS registrant registers the new plugin; Android and iOS registrants stay generated and gitignored.

**Why:** The label has one source. Tests do not need a platform plugin. Signing in removes the line because the login screen leaves the tree, which the app tests lock for the signed-in shell, a successful sign-in, and both sign-out paths.

[POS-002]

**Issue:** The formatter and both sign-in layouts need coverage that matches the visible contract.

**Suggestion:** `releaseVersionLabel` is a pure function, and its tests cover a build suffix (`0.1.1+2` → `v0.1.1`), no suffix (`0.1.0` → `v0.1.0`), and a long build number. The login widget test checks that `v0.1.1` sits between Hypomnema and the quote, uses `labelSmall`, is not italic, is centered in `onSurfaceVariant` on the phone, and is start-aligned in white at 85% opacity on the desktop brand panel, in light and dark. Those three test files passed locally.

**Why:** Placement, role, and color are asserted on the widgets that render them, and the auth gate tests assert visibility rather than only construction.
