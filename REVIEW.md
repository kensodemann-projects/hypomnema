# Review: PR #64 — Show the version on the sign-in screen

## Summary

Reviewed the resulting diff against `main` for the sign-in release label (formatter, startup wiring, login placement, and tests). The change matches the issue: a `v` prefix with no build number, shown between the title and the quote on the signed-out screen only. `flutter test` passed for `test/core/utils/release_version_test.dart`, `test/features/auth/ui/login_screen_test.dart`, and `test/app/app_test.dart`. Recommendation: **approve**. PERF-001 is complete: `main` starts the version read, then awaits Firebase, then awaits that version future. One optional note remains: omit the line when the platform version is empty.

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

**Issue:** `releaseVersionLabel` turns an empty string into `v`. `package_info_plus` uses that empty string on web when `version.json` cannot be loaded. The login screen always builds the version `Text` and both gaps, so a failed read shows a lone `v` between the title and the quote.

**Suggestion:** Return an empty label when the version name is blank, and keep the original single title-to-quote gap unless there is a label to show:

```dart
String releaseVersionLabel(String version) {
  final name = version.split('+').first.trim();
  if (name.isEmpty) {
    return '';
  }
  return 'v$name';
}
```

```dart
List<Widget> _versionLine({
  required double gap,
  required TextStyle style,
  TextAlign? textAlign,
}) {
  if (widget.versionLabel.isEmpty) {
    return [SizedBox(height: gap)];
  }
  return [
    SizedBox(height: gap),
    Text(
      widget.versionLabel,
      key: const Key('login-version'),
      textAlign: textAlign,
      style: style,
    ),
    SizedBox(height: gap),
  ];
}
```

Use `gap: 10` and `onSurfaceVariant` on the phone, and `gap: 12` with white at 85% opacity on the desktop brand panel. Add a unit test for `''` and a widget test that the key `login-version` is absent when `versionLabel` is empty.

**Why:** A bare `v` looks like a release name and does not tell the reader which build they are on. Omitting the line leaves the title and quote spaced as they are today. The helper also keeps the phone and desktop lines from drifting.

### ✅ Positive feedback

[POS-001]

**Issue:** The signed-in shell must not show a release label, and the login screen must not read the package itself.

**Suggestion:** `main` formats `PackageInfo.version` once. `MainApp` takes a required `versionLabel` and passes it only into `LoginScreen`. `Shell` is unchanged. Widget tests pass `v0.1.1` directly, so the screen stays free of `package_info_plus`. The committed macOS registrant registers the new plugin; Android and iOS registrants stay generated and gitignored.

**Why:** The label has one source. Tests do not need a platform plugin. Signing in removes the line because the login screen leaves the tree, which the app tests lock for the signed-in shell, a successful sign-in, and both sign-out paths.

[POS-002]

**Issue:** The formatter and both sign-in layouts need coverage that matches the visible contract.

**Suggestion:** `releaseVersionLabel` is a pure function, and its tests cover a build suffix (`0.1.1+2` → `v0.1.1`), no suffix (`0.1.0` → `v0.1.0`), and a long build number. The login widget test checks that `v0.1.1` sits between Hypomnema and the quote, uses `labelSmall`, is not italic, is centered in `onSurfaceVariant` on the phone, and is start-aligned in white at 85% opacity on the desktop brand panel, in light and dark. Those three test files passed locally.

**Why:** Placement, role, and color are asserted on the widgets that render them, and the auth gate tests assert visibility rather than only construction.
