# PLAN-63 — Show the version on the sign-in screen

Issue: [#63](https://github.com/kensodemann-projects/hypomnema/issues/63) (OPEN).

Related to [#59](https://github.com/kensodemann-projects/hypomnema/issues/59).

`LoginScreen` in `lib/features/auth/ui/login_screen.dart` builds `_phoneLayout` and `_desktopLayout`. On the phone, the `Hypomnema` title (`displaySmall`) sits 10px above `_phoneQuote`. On the desktop brand panel, `_brandContent` puts that title 12px above `_desktopQuote`. Neither layout shows a version. `main` in `lib/main.dart` constructs `MainApp` with the auth service and repositories only. `pubspec.yaml` is `0.1.0+1`, and no code reads that version.

**Decisions**

- `main` reads `PackageInfo` from `package_info_plus` and passes `releaseVersionLabel(packageInfo.version)` into `MainApp`. `MainApp` passes that string only to `LoginScreen`. The screen does not read the package.
- The line uses `labelSmall` on both layouts. It is not italic and not uppercase. The phone color is `colorScheme.onSurfaceVariant`. The desktop color is white at 85% opacity, the same color as the quote.
- The space above and below the line reuses the current title-to-quote gap: 10 on the phone and 12 on the desktop brand panel.

**Out of scope**

- The release command, changelog, and Android and macOS release builds from #59.
- An account or settings page, and a version line on the signed-in shell.

**Contract**

- `releaseVersionLabel('0.1.1+2')` is `v0.1.1`. A version with no build suffix, such as `0.1.0`, is `v0.1.0`.
- The signed-out sign-in screen shows that label between the Hypomnema title and the quote on phone and desktop.
- The signed-in shell does not show the label.

**File order**

| Order | Step       | Status | Files                                                                                                                          |
| ----- | ---------- | ------ | ------------------------------------------------------------------------------------------------------------------------------ |
| 1     | [STEP-001] | complete | `lib/core/utils/release_version.dart`, then `test/core/utils/release_version_test.dart`                                       |
| 2     | [STEP-002] | complete | `pubspec.yaml`, then `pubspec.lock`, `lib/main.dart`, `lib/app/app.dart`, `lib/features/auth/ui/login_screen.dart`, `test/app/app_test.dart`, `test/features/auth/ui/login_screen_test.dart` |

**Commit gate** — the human commits. A spot-check does not replace the gate.

```bash
make web
make check
```

`make check` runs `format-check`, `analyze`, and `test`. Every commit-gate command must succeed with no warning or error before that commit, except the Firebase CLI notice that another emulator suite is already running for project `kws-hypomnema`. The rules tests start their own emulator on port 8180 while the dev suite stays on port 8080. That notice does not fail the gate.

## [STEP-001] Format the released version label

**Status:** complete

**Acceptance criteria:** `releaseVersionLabel` prefixes the pubspec version name with `v` and drops the build number, so `0.1.1+2` becomes `v0.1.1`.

**Files**

1. `lib/core/utils/release_version.dart` — add `releaseVersionLabel`.
2. `test/core/utils/release_version_test.dart` — cover the version name with and without a build suffix.

**Change**

Add a public function next to the other helpers in `lib/core/utils/`:

```dart
String releaseVersionLabel(String version) {
  final name = version.split('+').first;
  return 'v$name';
}
```

Give it a one-line `///` comment: the label is a `v` prefix plus the version name, with no build number. The version name is the substring before the first `+`. `0.1.1+2` yields `v0.1.1`. `0.1.0` yields `v0.1.0`.

`test/core/utils/release_version_test.dart` follows the Given / when / then style in `test/core/utils/edit_window_test.dart`. Assert both inputs above.

**Spot-check**

`flutter test test/core/utils/release_version_test.dart`

- `0.1.1+2` is `v0.1.1`.
- `0.1.0` is `v0.1.0`.
- `2.37.132+10432` is `v2.37.132`.

**Done when:** those three labels hold, and the commit-gate commands succeed with no warning or error, except the Firebase emulator notice recorded above.

**Commit:** the commit-gate commands succeed with no warning or error, except the Firebase emulator notice recorded above.

## [STEP-002] Show the version under the sign-in title

**Status:** complete

**Acceptance criteria:** The signed-out sign-in screen shows the passed version label between the Hypomnema title and the quote on phone and desktop. The signed-in shell does not show it.

**Files**

1. `pubspec.yaml` — depend on `package_info_plus`.
2. `pubspec.lock` — record the resolved package from `flutter pub get`.
3. `lib/main.dart` — read `PackageInfo` and pass the label into `MainApp`.
4. `lib/app/app.dart` — require `versionLabel` and pass it only to `LoginScreen`.
5. `lib/features/auth/ui/login_screen.dart` — show the label in `_phoneLayout` and `_brandContent`.
6. `test/app/app_test.dart` — pass the label through every `MainApp`, and assert where it is visible.
7. `test/features/auth/ui/login_screen_test.dart` — assert placement, role, and color on both layouts.

**Change**

Add `package_info_plus: ^10.2.2` under `dependencies`, using the same caret style as the other packages, and run `flutter pub get`.

In `main`, after `WidgetsFlutterBinding.ensureInitialized()`, call `PackageInfo.fromPlatform()`. Pass `versionLabel: releaseVersionLabel(packageInfo.version)` into `MainApp`. Do not append `buildNumber`.

`MainApp` and `LoginScreen` each gain a required `String versionLabel`. `_AuthGate` passes it to `LoginScreen` and leaves `Shell` unchanged.

In `_phoneLayout`, between the title and `_phoneQuote`, add a centered `Text` with key `login-version`, styled with `textTheme.labelSmall` and `color: onSurfaceVariant`. Keep a `SizedBox(height: 10)` above it and below it. In `_brandContent`, between the title and `_desktopQuote`, add the same key and role, with `color: const Color(0xFFFFFFFF).withValues(alpha: 0.85)`, and a `SizedBox(height: 12)` above it and below it. Copy only the color. Leave the role's size, weight, height, and letter spacing alone. Do not set italic or uppercase.

`pumpLoginScreen` gains a `versionLabel` argument that defaults to `v0.1.1` and passes it to `LoginScreen`, so the existing cases keep building. Add one widget test that pumps `v0.1.1` at `kDesktopLayoutMinWidth - 200` and `kDesktopLayoutMinWidth + 1`, in light and dark. On each, the text `v0.1.1` is found once, its top is at or below the bottom of `Hypomnema`, and the quote's top is at or below the version line. The phone quote is `_phoneQuote`; the desktop quote is `_desktopQuote`. The role matches `labelSmall` through the existing `expectRole` helper. `fontStyle` is null. Phone `textAlign` is `TextAlign.center` and the color is `onSurfaceVariant`. Desktop `textAlign` is null and the color is white at 85% opacity.

In `test/app/app_test.dart`, pass `versionLabel: 'v0.1.1'` to every `MainApp`. The signed-out login test finds that text. The signed-in shell test, and the test that reaches the shell after a successful sign-in, do not find it. The sign-out tests find it again once the login screen returns.

**Spot-check**

`flutter test test/features/auth/ui/login_screen_test.dart test/app/app_test.dart`

- Phone and desktop sign-in screens show `v0.1.1` between the title and the quote, as `labelSmall`, in the quote's color.
- The signed-in shell does not show `v0.1.1`. After sign-out, the login screen shows it again.

**Done when:** the sign-in screen shows the label on both layouts, the signed-in shell does not, and the commit-gate commands succeed with no warning or error, except the Firebase emulator notice recorded above.

**Commit:** the commit-gate commands succeed with no warning or error, except the Firebase emulator notice recorded above.
