# PLAN-69 — Safe area

Issue: [#69](https://github.com/kensodemann-projects/hypomnema/issues/69) (open).

#69 names Android. The same gap exists wherever the view reports padding. On Android the app runs edge-to-edge (target SDK 36), and `FlutterView.onApplyWindowInsets` reports the status bar, navigation bar, and display-cutout safe insets as view padding. On iOS the embedder copies `UIView.safeAreaInsets` into that same padding. The macOS, Windows, and Linux embedders currently send size and scale only, so their padding stays zero. `SafeArea` reads `MediaQuery.padding` on every platform and adds nothing when that padding is zero.

`MainApp` in `lib/app/app.dart` builds a `MaterialApp` with no `builder`. `PhoneScaffold` and `DesktopScaffold` in `lib/app/shell.dart` put every destination in a `Scaffold` body with no `SafeArea`. `JournalScreen._phoneLayout` and `LoginScreen._desktopLayout` do the same, so the journal title, the navigation rail, and the login brand panel lay out from the physical edges. `LoginScreen._phoneLayout`, `_PhoneEntryScreen`, and `_PhoneEditor` already wrap their bodies in `SafeArea`. `NavigationBar` does too, so the phone bar's own icons clear a bottom inset.

## Decisions

- Inset the UI once, in `MainApp`'s `MaterialApp.builder`, with a `SafeArea` on all four sides. It follows `MediaQuery.padding` and does not check `TargetPlatform`. The builder wraps the navigator, so login, the shell, pushed routes, and dialogs all sit inside that inset. A platform that later reports padding is covered. A platform whose padding stays zero is unchanged.
- Paint the inset band with `ThemeData.scaffoldBackgroundColor` so the system bars sit on the theme color in light and dark.
- Leave `SafeArea.maintainBottomViewPadding` false so an open keyboard does not add a second gap. `MediaQuery.padding.bottom` is already zero while the keyboard is open.
- Leave the existing per-screen `SafeArea` widgets in place. The root inset consumes the padding, so those widgets add no second gap.

## Out of scope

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

## [STEP-001] Inset the app to the safe area

**Status:**

**Acceptance criteria:** Wherever `MediaQuery.padding` is non-zero, the login screen, the phone shell, and the desktop shell lay out inside it. The inset is the same on every `TargetPlatform`. Zero padding leaves those layouts where they are.

**Files**

1. `lib/app/app.dart` — `MainApp.build` insets the navigator with `SafeArea`.
2. `test/app/app_test.dart` — asserts that inset for the phone shell, the desktop shell, and login, on Android and on Linux.

**Change**

`SafeArea`, `ColoredBox`, and `Theme` come from the existing `package:material_ui/material_ui.dart` import. Do not branch on `defaultTargetPlatform`.

On the `MaterialApp` in `MainApp.build`, set `builder` so the navigator child is wrapped in a `ColoredBox` of `Theme.of(context).scaffoldBackgroundColor` and then a `SafeArea` on all four sides. Use `child ?? const SizedBox.shrink()` when the builder child is null. Do not set `maintainBottomViewPadding`.

In `test/app/app_test.dart`, import `debugDefaultTargetPlatformOverride` and `TargetPlatform` from `package:flutter/foundation.dart`, and `FakeViewPadding` from `dart:ui`. Drive the inset tests with both `tester.view.padding` and `tester.view.viewPadding` set to `FakeViewPadding(left: 9, top: 24, right: 13, bottom: 48)`, after `setLogicalViewportSize` (so the device pixel ratio is 1 and logical pixels match physical pixels). Those four numbers stand for a side cutout, the status bar, and the navigation bar. Reset the platform override, the view padding, and the view's view padding in `addTearDown`.

Widths stay expressions on `kDesktopLayoutMinWidth`: phone is `kDesktopLayoutMinWidth - 200` by 800, desktop is `kDesktopLayoutMinWidth + 1` by 800.

The phone shell rect is left 9, top 24, right `(kDesktopLayoutMinWidth - 200) - 13`, bottom `800 - 48`. The desktop shell rect is left 9, top 24, right `(kDesktopLayoutMinWidth + 1) - 13`, bottom `800 - 48`.

- Signed in, phone width: `PhoneScaffold` uses the phone rect. Open Journal and expect the `journal-title` text's top to be at least 24 and strictly less than 48, so the existing screen padding does not add a second status-bar gap.
- Signed in, desktop width: `DesktopScaffold` uses the desktop rect.
- Signed out, phone width: the login `Scaffold` uses the phone rect. Signed out, desktop width: `login-brand`'s top-left is `Offset(9, 24)`.
- Repeat the signed-in phone rect with `debugDefaultTargetPlatformOverride` set to `TargetPlatform.android` and again to `TargetPlatform.linux`. Both rects match. The existing `MainApp` tests keep zero view padding and still find the shell and login at the view origin.

**Spot-check**

```bash
flutter test test/app/app_test.dart
```

- The new inset tests pass.
- The existing `MainApp` tests still pass.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase CLI notice that another emulator suite is already running for project `kws-hypomnema`.

**Commit:** the commit-gate commands succeed with no warning or error, except that Firebase CLI notice.
