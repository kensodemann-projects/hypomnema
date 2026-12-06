# PLAN-68 — Sign-in logo as the app icon

Issue: [#68](https://github.com/kensodemann-projects/hypomnema/issues/68) (open).

Launcher icons are still the default Flutter logo. Android points `android:icon` at `@mipmap/ic_launcher`, and the only assets are the five `mipmap-*/ic_launcher.png` files. iOS and macOS use the PNG sets in `AppIcon.appiconset`. Windows loads `windows/runner/resources/app_icon.ico` through `IDI_APP_ICON` in `win32_window.cpp`. The web shell uses `web/favicon.png`, `web/icons/Icon-192.png`, `web/icons/Icon-512.png`, and the two maskable icons; `web/index.html` links the apple-touch icon at `icons/Icon-192.png`. `my_application_activate` never sets a window icon, and `linux/CMakeLists.txt` installs none. The mark those icons should use is `_HypomnemaLogoPainter` in `lib/features/auth/ui/hypomnema_logo.dart`, the same graphic as `docs/ui-mockups/desktop/logo.svg`.

**Decisions**

- Icons other than the full-bleed slots and the Android adaptive layers are rasters of `docs/ui-mockups/desktop/logo.svg`, including the rounded corners and the transparent pixels outside them.
- iOS, macOS, and the maskable web icons are an opaque full-bleed square: the same gradient and mark, with the background extended to the canvas edges and no transparent pixels. The apple-touch icon stays `web/icons/Icon-192.png`, so it uses the rounded logo.
- Android keeps a legacy `ic_launcher.png` at each existing density and adds an adaptive icon under the same `@mipmap/ic_launcher` name. The adaptive background is the full-bleed gradient. The adaptive foreground is the document, fold, rules, and bookmark only, with the 96 viewBox placed in the center 66 of the 108 canvas.
- Commit the platform image files in the paths each step names.

**Out of scope**

- `web/manifest.json` `theme_color`, `background_color`, and `description`, and the description meta tag in `web/index.html`
- iOS `LaunchImage` and Android `launch_background.xml`
- An Android monochrome (themed) adaptive layer
- `HypomnemaLogo` and `docs/ui-mockups/desktop/logo.svg`
- Makefile targets for platforms other than web

**Icon graphic**

`docs/ui-mockups/desktop/logo.svg` is a 96 viewBox. The background is a rounded rect, `rx` 22, with a linear gradient from top-left `#6E78F0` to bottom-right `#3A44B8`. The document is `#FFFFFF`, the fold and the three rules are `#C9CDFB`, and the bookmark is `#F2B64C`. The rules are round rects at (32, 42, 30×4), (32, 52, 30×4), and (32, 62, 20×4), each with `rx` 2.

An exact raster keeps that file, including the transparent corners. A full-bleed raster uses the same paths and gradient, with the background rect covering the viewBox and `rx` removed, and the PNG has no alpha channel.

The adaptive foreground maps a point `(x, y)` in the 96 viewBox to `(21 + x × 66/96, 21 + y × 66/96)` in a 108 viewport. Scale radii and relative path deltas by `66/96`. Translate absolute coordinates after scaling. The maskable, iOS, and macOS full-bleed icons do not use this inset. Their mark stays in the same place relative to the 96 viewBox.

**File order**

| Order | Step       | Status | Files |
| ----- | ---------- | ------ | ----- |
| 1     | [STEP-001] | complete | `web/favicon.png`, then `web/icons/Icon-192.png`, then `web/icons/Icon-512.png`, then `web/icons/Icon-maskable-192.png`, then `web/icons/Icon-maskable-512.png` |
| 2     | [STEP-002] | complete | `android/app/src/main/res/mipmap-mdpi/ic_launcher.png`, then `android/app/src/main/res/mipmap-hdpi/ic_launcher.png`, then `android/app/src/main/res/mipmap-xhdpi/ic_launcher.png`, then `android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png`, then `android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png`, then `android/app/src/main/res/drawable/ic_launcher_background.xml`, then `android/app/src/main/res/drawable/ic_launcher_foreground.xml`, then `android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml` |
| 3     | [STEP-003] | complete | `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@1x.png`, then `Icon-App-20x20@2x.png`, then `Icon-App-20x20@3x.png`, then `Icon-App-29x29@1x.png`, then `Icon-App-29x29@2x.png`, then `Icon-App-29x29@3x.png`, then `Icon-App-40x40@1x.png`, then `Icon-App-40x40@2x.png`, then `Icon-App-40x40@3x.png`, then `Icon-App-60x60@2x.png`, then `Icon-App-60x60@3x.png`, then `Icon-App-76x76@1x.png`, then `Icon-App-76x76@2x.png`, then `Icon-App-83.5x83.5@2x.png`, then `Icon-App-1024x1024@1x.png` |
| 4     | [STEP-004] | complete | `macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_16.png`, then `app_icon_32.png`, then `app_icon_64.png`, then `app_icon_128.png`, then `app_icon_256.png`, then `app_icon_512.png`, then `app_icon_1024.png` |
| 5     | [STEP-005] | complete | `windows/runner/resources/app_icon.ico` |
| 6     | [STEP-006] | complete | `linux/app_icon.png`, then `linux/com.kensodemann.hypomnema.desktop`, then `linux/CMakeLists.txt`, then `linux/runner/my_application.cc` |

**Commit gate**

The human commits. A spot-check does not replace the gate. `make check` already runs `test`.

```bash
make web
make check
```

Every commit-gate command must succeed with no warning or error before that commit, except the Firebase CLI notice that another emulator suite is already running for project `kws-hypomnema`. The rules tests start their own emulator on port 8180 while the dev suite stays on port 8080. That notice does not fail the gate.

## [STEP-001] Replace the web icons with the sign-in logo

**Status:** complete

**Acceptance criteria:** The favicon, `Icon-192`, and `Icon-512` show the sign-in logo, including its rounded corners. The two maskable icons show the same mark on an opaque full-bleed gradient. The apple-touch icon is `Icon-192`.

**Files**

1. `web/favicon.png` — exact logo at 16×16
2. `web/icons/Icon-192.png` — exact logo at 192×192
3. `web/icons/Icon-512.png` — exact logo at 512×512
4. `web/icons/Icon-maskable-192.png` — full-bleed logo at 192×192
5. `web/icons/Icon-maskable-512.png` — full-bleed logo at 512×512

**Change**

Replace each PNG in place. Keep the current pixel sizes. The favicon and the two `Icon-*` files are exact rasters, with an alpha channel for the corners outside the rounded rect. The two maskable files are full-bleed rasters with no alpha channel. Leave `web/index.html` and `web/manifest.json` unchanged. They already point at these files, and the apple-touch link already uses `icons/Icon-192.png`. This step has no test file.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error other than the emulator notice under Commit gate.

**Commit:** the commit-gate commands succeed with no warning or error other than the emulator notice under Commit gate.

## [STEP-002] Replace the Android launcher icon and add an adaptive icon

**Status:** complete

**Acceptance criteria:** Each legacy `ic_launcher.png` shows the sign-in logo at its current size. On API 26 and above, `@mipmap/ic_launcher` is the adaptive icon: a full-bleed gradient behind the mark, with the mark inside the center 66 of the 108 canvas.

**Files**

1. `android/app/src/main/res/mipmap-mdpi/ic_launcher.png` — exact logo at 48×48
2. `android/app/src/main/res/mipmap-hdpi/ic_launcher.png` — exact logo at 72×72
3. `android/app/src/main/res/mipmap-xhdpi/ic_launcher.png` — exact logo at 96×96
4. `android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png` — exact logo at 144×144
5. `android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png` — exact logo at 192×192
6. `android/app/src/main/res/drawable/ic_launcher_background.xml` — full-bleed gradient, no mark
7. `android/app/src/main/res/drawable/ic_launcher_foreground.xml` — mark only, safe-zone inset
8. `android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml` — adaptive icon wiring

**Change**

Replace the five mipmap PNGs with exact rasters at those sizes, keeping an alpha channel for the rounded corners.

Add `ic_launcher_background.xml` as a 108×108 vector. One path covers the viewport and fills with a linear gradient from top-left `#6E78F0` to bottom-right `#3A44B8`. No document, fold, rules, or bookmark.

Add `ic_launcher_foreground.xml` as a 108×108 vector. Draw the document, fold, rules, and bookmark from `logo.svg` with the adaptive map in **Icon graphic**. Fill them with `#FFFFFF`, `#C9CDFB`, `#C9CDFB`, and `#F2B64C`. Leave every other pixel transparent.

Add `mipmap-anydpi-v26/ic_launcher.xml`:

```xml
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/ic_launcher_background"/>
    <foreground android:drawable="@drawable/ic_launcher_foreground"/>
</adaptive-icon>
```

Leave `AndroidManifest.xml` unchanged. `android:icon` is already `@mipmap/ic_launcher`, and the v26 resource replaces the mipmap PNGs on API 26 and above. This step has no test file.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error other than the emulator notice under Commit gate.

**Commit:** the commit-gate commands succeed with no warning or error other than the emulator notice under Commit gate.

## [STEP-003] Replace the iOS app icon with the full-bleed logo

**Status:** complete

**Acceptance criteria:** Every image in the iOS `AppIcon` set is the opaque full-bleed logo at its current pixel size.

**Files**

1. `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@1x.png` — 20×20
2. `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@2x.png` — 40×40
3. `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@3x.png` — 60×60
4. `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@1x.png` — 29×29
5. `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@2x.png` — 58×58
6. `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@3x.png` — 87×87
7. `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@1x.png` — 40×40
8. `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@2x.png` — 80×80
9. `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@3x.png` — 120×120
10. `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-60x60@2x.png` — 120×120
11. `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-60x60@3x.png` — 180×180
12. `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-76x76@1x.png` — 76×76
13. `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-76x76@2x.png` — 152×152
14. `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-83.5x83.5@2x.png` — 167×167
15. `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png` — 1024×1024

**Change**

Replace each PNG with the full-bleed logo at that pixel size. Each file is opaque and has no alpha channel. Leave `Contents.json` unchanged. The filenames already match its entries. This step has no test file.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error other than the emulator notice under Commit gate.

**Commit:** the commit-gate commands succeed with no warning or error other than the emulator notice under Commit gate.

## [STEP-004] Replace the macOS app icon with the full-bleed logo

**Status:** complete

**Acceptance criteria:** Every image in the macOS `AppIcon` set is the opaque full-bleed logo at its current pixel size.

**Files**

1. `macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_16.png` — 16×16
2. `macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_32.png` — 32×32
3. `macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_64.png` — 64×64
4. `macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_128.png` — 128×128
5. `macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_256.png` — 256×256
6. `macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_512.png` — 512×512
7. `macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_1024.png` — 1024×1024

**Change**

Replace each PNG with the full-bleed logo at that pixel size. Each file is opaque and has no alpha channel. Leave `Contents.json` unchanged. It already maps the 2x slots onto these files (`app_icon_32.png` for 16@2x, `app_icon_64.png` for 32@2x, `app_icon_256.png` for 128@2x, `app_icon_512.png` for 256@2x, and `app_icon_1024.png` for 512@2x). This step has no test file.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error other than the emulator notice under Commit gate.

**Commit:** the commit-gate commands succeed with no warning or error other than the emulator notice under Commit gate.

## [STEP-005] Replace the Windows app icon with the sign-in logo

**Status:** complete

**Acceptance criteria:** `app_icon.ico` shows the sign-in logo, and Windows still loads that file as `IDI_APP_ICON`.

**Files**

1. `windows/runner/resources/app_icon.ico` — exact logo at 16, 32, 48, and 256

**Change**

Replace `app_icon.ico` with one icon that contains 32-bit images of the exact logo at 16×16, 32×32, 48×48, and 256×256, including the transparent corners. Leave `windows/runner/Runner.rc`, `windows/runner/resource.h`, and `windows/runner/win32_window.cpp` unchanged. `Runner.rc` already maps `IDI_APP_ICON` to `resources\app_icon.ico`, and `win32_window.cpp` already loads `IDI_APP_ICON`. This step has no test file.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error other than the emulator notice under Commit gate.

**Commit:** the commit-gate commands succeed with no warning or error other than the emulator notice under Commit gate.

## [STEP-006] Add the Linux app icon

**Status:** complete

**Acceptance criteria:** The Linux runner has a 256×256 sign-in logo, sets it as the window icon from the bundle `data` directory, and installs a desktop entry whose icon name is `com.kensodemann.hypomnema`.

**Files**

1. `linux/app_icon.png` — exact logo at 256×256
2. `linux/com.kensodemann.hypomnema.desktop` — launcher entry for `APPLICATION_ID`
3. `linux/CMakeLists.txt` — install the png and the desktop entry into the bundle
4. `linux/runner/my_application.cc` — set the window icon in `my_application_activate`

**Change**

Add `linux/app_icon.png` as a 256×256 exact raster, with an alpha channel for the rounded corners.

Add `linux/com.kensodemann.hypomnema.desktop`:

```ini
[Desktop Entry]
Type=Application
Name=hypomnema
Exec=hypomnema
Icon=com.kensodemann.hypomnema
Terminal=false
StartupWMClass=com.kensodemann.hypomnema
```

`Name` matches the header-bar title in `my_application_activate`. `Exec` matches `BINARY_NAME`. `Icon` and `StartupWMClass` match `APPLICATION_ID`, which `my_application_new` already passes to `g_set_prgname`.

In `linux/CMakeLists.txt`, after the ICU data `install`, add three `install` rules with `COMPONENT Runtime`:

- `app_icon.png` to `${INSTALL_BUNDLE_DATA_DIR}`
- `app_icon.png` to `${CMAKE_INSTALL_PREFIX}/share/icons/hicolor/256x256/apps`, renamed `${APPLICATION_ID}.png`
- `${APPLICATION_ID}.desktop` to `${CMAKE_INSTALL_PREFIX}/share/applications`

In `linux/runner/my_application.cc`, define this above `my_application_activate` and call it after `gtk_window_set_default_size`. A missing file leaves the default icon and still lets the window open.

```c
static void set_window_icon(GtkWindow* window) {
  g_autofree gchar* exe_path = g_file_read_link("/proc/self/exe", nullptr);
  if (exe_path == nullptr) {
    return;
  }
  g_autofree gchar* exe_dir = g_path_get_dirname(exe_path);
  g_autofree gchar* icon_path =
      g_build_filename(exe_dir, "data", "app_icon.png", nullptr);
  (void)gtk_window_set_icon_from_file(window, icon_path, nullptr);
}
```

The bundle binary lives in the install prefix, and `INSTALL_BUNDLE_DATA_DIR` is `<prefix>/data`, so `<executable-dir>/data/app_icon.png` is the file the first install rule copies. The commit gate does not compile the Linux runner. Keep this function free of warnings under the runner target’s `-Wall -Werror`. This step has no test file.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error other than the emulator notice under Commit gate.

**Commit:** the commit-gate commands succeed with no warning or error other than the emulator notice under Commit gate.
