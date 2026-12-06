## Summary

Reviewed the `main` diff for pull request #80, which replaces the Flutter launcher assets with the sign-in logo on web, Android, iOS, macOS, Windows, and Linux. Root `PLAN.md` is excluded. The artwork, pixel sizes, and per-platform treatments are in good shape. Request changes: Safari paints the apple-touch icon's transparent corners black, and the Linux desktop entry is installed into the relocatable bundle, so a Wayland dock never picks up the new icon.

## Finding counts

| Category                                   | Count |
| ------------------------------------------ | ----: |
| 🔒 Security concerns (immediate attention) |     0 |
| ⚡ Performance issues/optimizations        |     0 |
| 🧹 Code cleanup and maintainability        |     0 |
| 📚 Documentation gaps                      |     0 |
| ✅ Positive feedback                       |     2 |
| 🚨 Critical blockers                       |     2 |
| 💭 Questions for discussion                |     0 |
| **Total**                                  |     **4** |

## Findings

[POS-001]

**Issue:** The replaced launcher assets are the sign-in mark, and each file uses the treatment that platform actually displays.

**Suggestion:** Keep this split. `web/favicon.png`, `web/icons/Icon-192.png`, `web/icons/Icon-512.png`, the five `mipmap-*/ic_launcher.png` files, `windows/runner/resources/app_icon.ico`, and `linux/app_icon.png` are the rounded logo with transparent corners. iOS, macOS, and the two maskable web icons are the same gradient and mark painted to an opaque square. Sampled corners are `#6E78F0` at the top-left and `#3A44B8` at the bottom-right, the same stops as `_HypomnemaLogoPainter`. Pixel sizes match the catalogs already in the tree: every iOS slot in `Contents.json` (including 167×167 for 83.5pt @2x), every macOS slot, Android mdpi through xxxhdpi, web 16 / 192 / 512, and ICO frames at 16, 32, 48, and 256. iOS and macOS files are RGB with no alpha channel. The 192px rounded file is shared by Android xxxhdpi and `Icon-192.png`; the 1024px full-bleed file is shared by the iOS marketing icon and `app_icon_1024.png`; the 512px full-bleed file is shared by `Icon-maskable-512.png` and `app_icon_512.png`.

**Why:** App Store and macOS icon checks reject an alpha channel, and a system mask over a pre-rounded transparent icon leaves gaps at the corners. The transparent files are the graphic from `HypomnemaLogo` and `docs/ui-mockups/desktop/logo.svg` on the platforms that show the file as drawn. `Runner.rc` already maps `IDI_APP_ICON` to `resources\app_icon.ico`, and `web/manifest.json` already points at the four web icons with `purpose: maskable` on the opaque pair.

[POS-002]

**Issue:** The Android adaptive icon uses the logo's own geometry.

**Suggestion:** Keep the foreground paths aligned with `docs/ui-mockups/desktop/logo.svg`: white document, `#C9CDFB` fold and rules, `#F2B64C` bookmark. The group scale `0.6875` and translation `21` map the 96-unit viewBox onto the center 66dp of the 108dp canvas. The background gradient uses the painter's two stops. `mipmap-anydpi-v26/ic_launcher.xml` selects that pair on API 26+, and the density PNGs remain the pre-26 launcher icons.

**Why:** Launchers mask the 108dp canvas, and the 66dp inset is the adaptive-icon safe zone, so the bookmark and the page stay inside the mask. The vector is the same drawing as the sign-in logo, placed for that mask.

[BLK-001]

**Issue:** `web/index.html` still sets the apple-touch icon to `icons/Icon-192.png`. That file is now 192×192 RGBA, and its four corners are fully transparent. Safari Web Clip fills transparent apple-touch pixels with black, so Add to Home Screen shows black corners around the rounded mark.

**Suggestion:** Point the apple-touch link at the opaque full-bleed icon already in the tree:

```html
<link rel="apple-touch-icon" href="icons/Icon-maskable-192.png">
```

`Icon-maskable-192.png` is 192×192 RGB, with the same mark and the gradient painted to the edges. iOS rounds that square itself. Leave `Icon-192.png` as the manifest icon.

**Why:** The issue requires the apple-touch icon to be this logo. Black corners are a different result. The maskable file is the same artwork with the corners filled, so the href change needs no new drawing.

**Documentation:** https://developer.apple.com/library/archive/documentation/AppleApplications/Reference/SafariWebContent/ConfiguringWebApplications/ConfiguringWebApplications.html

[BLK-002]

**Issue:** The Linux dock icon is not registered with the session. `linux/CMakeLists.txt` installs `com.kensodemann.hypomnema.desktop` to `${CMAKE_INSTALL_PREFIX}/share/applications` and the PNG to `${CMAKE_INSTALL_PREFIX}/share/icons/hicolor/256x256/apps`. `flutter build linux` and `flutter run` set that prefix to the relocatable bundle (`build/linux/<arch>/<mode>/bundle`). Desktop sessions look in `~/.local/share` and `/usr/share`, so they never load this desktop file or this icon name. `Exec=hypomnema` expects a binary on `PATH`; the bundle binary is `bundle/hypomnema`. `set_window_icon` in `linux/runner/my_application.cc` loads `<executable-dir>/data/app_icon.png` and calls `gtk_window_set_icon_from_file`, which sets the X11 window icon. On Wayland, GNOME ignores that call and takes the dock icon from the desktop file `Icon=`, matched to the existing `APPLICATION_ID` (`com.kensodemann.hypomnema`) and `StartupWMClass`. A missing file fails silently because the `GError` is discarded.

**Suggestion:** Keep the `data/app_icon.png` install and the window-icon call for X11. Stop installing `share/applications` and `share/icons` under the bundle prefix. Register the dock icon on a path the session searches, and set `Exec` to the absolute path of the binary:

```ini
[Desktop Entry]
Type=Application
Name=hypomnema
Exec=/absolute/path/to/hypomnema
Icon=com.kensodemann.hypomnema
Terminal=false
StartupWMClass=com.kensodemann.hypomnema
```

For a local Wayland session, install once (an every-build copy into `$HOME` from the bundle `install()` rules would write outside the build tree on every `flutter run`):

```bash
mkdir -p ~/.local/share/applications \
  ~/.local/share/icons/hicolor/256x256/apps
cp linux/app_icon.png \
  ~/.local/share/icons/hicolor/256x256/apps/com.kensodemann.hypomnema.png
cp linux/com.kensodemann.hypomnema.desktop \
  ~/.local/share/applications/
update-desktop-database ~/.local/share/applications
gtk-update-icon-cache -f ~/.local/share/icons/hicolor
```

A packaged install uses the same two destinations under `/usr/share` or `/usr/local/share`, with `Exec` set to that package's binary. Report a failed `gtk_window_set_icon_from_file` with `g_warning` so a missing `data/app_icon.png` shows up in the log. The application id, icon name, desktop-file name, and `StartupWMClass` already match; the install location and `Exec` are the parts to change.

**Why:** The issue requires a Linux app icon. The PNG in `data/` is the right artwork, and the window-icon call covers X11. The dock on the desktop this runner targets (GNOME, as in the comment in `my_application_activate`) updates only when the desktop file and the hicolor icon are on an XDG data path and `Exec` can start the binary.
