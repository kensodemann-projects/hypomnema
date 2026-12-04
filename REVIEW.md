# Review: PR #64 — Show the version on the sign-in screen

## Summary

Reviewed the resulting diff against `main` for the sign-in release label (formatter, startup wiring, login placement, and tests). The change matches the issue: a `v` prefix with no build number, shown between the title and the quote on the signed-out screen only. `flutter test` passed for `test/core/utils/release_version_test.dart`, `test/features/auth/ui/login_screen_test.dart`, and `test/app/app_test.dart`. Recommendation: **approve**. Two optional notes: omit the line when the platform version is empty, and overlap the version read with Firebase startup.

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

**Issue:** `main` waits for `PackageInfo.fromPlatform()` before it starts Firebase. On web that call fetches `version.json`. Firebase init does not need the version, and the version read does not need Firebase, so the two waits run one after the other and delay the first frame.

**Suggestion:** Call `PackageInfo.fromPlatform()` and keep the `Future` without awaiting it. Then run the existing Firebase block. Await the version future after Firebase finishes, and only then call `runApp`. `runApp` still waits until both have finished. The version read is already in flight during the Firebase await, because the `Future` started on the first line:

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final packageInfoFuture = PackageInfo.fromPlatform();
  final initializeFirebase =
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.macOS;
  if (initializeFirebase) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    // existing emulator setup unchanged
  }
  final packageInfo = await packageInfoFuture;
  runApp(
    MainApp(
      // existing arguments unchanged
      versionLabel: releaseVersionLabel(packageInfo.version),
    ),
  );
}
```

**Why:** `PackageInfo.fromPlatform()` returns a `Future` and starts its work immediately. Leaving that `Future` unawaited lets `main` reach `await Firebase.initializeApp` while the version fetch continues. Dart runs both waits on the same event loop, so the time until `runApp` is the longer wait, not the two waits added together. Awaiting `packageInfoFuture` afterward only collects a result that may already be done. On web the version read is a `version.json` fetch, so the overlap is the useful part. On Android and macOS the plugin call is cheap, and starting it early is harmless.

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
