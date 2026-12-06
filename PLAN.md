# PLAN-69 — Android safe area

Issue: [#69](https://github.com/kensodemann-projects/hypomnema/issues/69) (open).

On Android the app runs edge-to-edge (target SDK 36). `FlutterView.onApplyWindowInsets` reports the status bar, navigation bar, and display-cutout safe insets as view padding, and `SafeArea` is what consumes that padding. `MainApp` in `lib/app/app.dart` builds a `MaterialApp` with no `builder`. `PhoneScaffold` and `DesktopScaffold` in `lib/app/shell.dart` put every destination in a `Scaffold` body with no `SafeArea`. `JournalScreen._phoneLayout` and `LoginScreen._desktopLayout` do the same, so the journal title, the navigation rail, and the login brand panel lay out from the physical edges. `LoginScreen._phoneLayout`, `_PhoneEntryScreen`, and `_PhoneEditor` already wrap their bodies in `SafeArea`. `NavigationBar` does too, so the phone bar's own icons clear the navigation bar.

## Decisions

- Inset the Android UI once, in `MainApp`'s `MaterialApp.builder`, when `defaultTargetPlatform` is `TargetPlatform.android`. `SafeArea` pads all four sides from `MediaQuery` padding, which is where Flutter puts the status bar, navigation bar, and display-cutout safe insets. The builder wraps the navigator, so login, the shell, pushed routes, and dialogs all sit inside that inset.
- Paint the inset band with `ThemeData.scaffoldBackgroundColor` so the system bars sit on the theme color in light and dark.
- Leave `SafeArea.maintainBottomViewPadding` false so an open keyboard does not add a second gap. `MediaQuery.padding.bottom` is already zero while the keyboard is open.
- Leave the existing per-screen `SafeArea` widgets in place. The root inset consumes the padding, so those widgets add no second gap.

## Out of scope

- iOS, web, Linux, macOS, and Windows.
- Removing the `SafeArea` widgets already on the phone login, the journal entry screen, and the phone journal editor.
- Android styles, the manifest, and opting out of edge-to-edge.
- Status-bar icon color. `MaterialApp` already sets it from the theme brightness.
- Issues #68 and #70.

## File order

| Order | Step       | Status | Files                                          |
| ----- | ---------- | ------ | ---------------------------------------------- |
| 1     | [STEP-001] |        | `lib/app/app.dart`, then `test/app/app_test.dart` |

## Commit gate

The human commits. A spot-check does not replace the gate.

```bash
make web
make check
```

Every commit-gate command must succeed with no warning or error before that commit, except the Firebase CLI notice that another emulator suite is already running for project `kws-hypomnema`. The rules tests start their own emulator on port 8180 while the dev suite stays on port 8080. That notice does not fail the gate.

## [STEP-001] Inset the Android app to the safe area

**Status:**

**Acceptance criteria:** On Android, the login screen, the phone shell, and the desktop shell lay out inside the status-bar, navigation-bar, and display-cutout insets. The same insets do not move the shell on any other platform.

**Files**

1. `lib/app/app.dart` — `MainApp.build` insets the Android navigator.
2. `test/app/app_test.dart` — asserts that inset for Android phone, Android desktop, and a non-Android phone.

**Change**

Import `defaultTargetPlatform` from `package:flutter/foundation.dart`. `SafeArea`, `ColoredBox`, and `Theme` come from the existing `package:material_ui/material_ui.dart` import.

On the `MaterialApp` in `MainApp.build`, set `builder` so that when `defaultTargetPlatform` is `TargetPlatform.android` the navigator child is wrapped in a `ColoredBox` of `Theme.of(context).scaffoldBackgroundColor` and then a `SafeArea` on all four sides. Use `child ?? const SizedBox.shrink()` when the builder child is null. On every other platform, return that child unchanged. Do not set `maintainBottomViewPadding`.

In `test/app/app_test.dart`, import `debugDefaultTargetPlatformOverride` and `TargetPlatform` from `package:flutter/foundation.dart`, and `FakeViewPadding` from `dart:ui`. Add three widget tests. Each one calls `setLogicalViewportSize` first (so the device pixel ratio is 1 and logical pixels match physical pixels), then sets both `tester.view.padding` and `tester.view.viewPadding` to `FakeViewPadding(left: 9, top: 24, right: 13, bottom: 48)`. Those four numbers stand for a display cutout on the sides, the status bar on top, and the navigation bar on the bottom. Reset the platform override, the view padding, and the view's view padding in `addTearDown`.

Widths stay expressions on `kDesktopLayoutMinWidth`: phone is `kDesktopLayoutMinWidth - 200` by 800, desktop is `kDesktopLayoutMinWidth + 1` by 800.

- Android (`debugDefaultTargetPlatformOverride = TargetPlatform.android`), signed in, phone width: `PhoneScaffold`'s rect is left 9, top 24, right `(kDesktopLayoutMinWidth - 200) - 13`, bottom `800 - 48`. Open Journal and expect the `journal-title` text's top to be at least 24 and strictly less than 48, so the existing screen padding does not add a second status-bar gap.
- Android, signed in, desktop width: `DesktopScaffold`'s rect is left 9, top 24, right `(kDesktopLayoutMinWidth + 1) - 13`, bottom `800 - 48`.
- Android, signed out, phone width: the login `Scaffold` uses that same phone rect. Signed out, desktop width: `login-brand`'s top-left is `Offset(9, 24)`.
- `TargetPlatform.linux`, signed in, phone width, with the same view padding: `PhoneScaffold`'s rect is the full view, origin `Offset.zero` and bottom-right `Offset(kDesktopLayoutMinWidth - 200, 800)`.

**Spot-check**

```bash
flutter test test/app/app_test.dart
```

- The new inset tests pass.
- The existing `MainApp` tests still pass.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase CLI notice that another emulator suite is already running for project `kws-hypomnema`.

**Commit:** the commit-gate commands succeed with no warning or error, except that Firebase CLI notice.
