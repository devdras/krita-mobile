# Changelog

## 0.6.0 — 2026-12-23
- **Renamed to Krita Touch** (`krita-touch-0.6.0.apk`, launcher & UI branding).
- **Branded Launch Splash & Zero Startup Flash:** Added dark `#111116` launch splash with centered icon and synchronous Touch Studio init so desktop UI never flashes on startup (#5, #6).
- **Movable Dock (`Top` / `Left` / `Right`):** Drag the dock grip or use `Menu → Prefs → Toolbar Dock Position` to dock horizontally at top or vertically on left/right for phones, tablets, and left/right-handed use (#8).
- **Undo History Selector:** Added History clock button to the Undo/Redo pill opening a scrollable action stack to jump directly to any undo/redo step (#9).
- **Smooth Gallery Preset Scrolling:** Rewrote phone Quick Start Canvas strip with direct pointer-drag + momentum animation so horizontal scrolling is smooth on Android Qt 6 (#7).
- **Tools Popover Reliability:** Positioned & clamped all popovers strictly inside viewport before showing/raising so `Tools` always renders cleanly on Qt 6 (#10).
- **Automated UI Test Suite:** Added `docs/TEST_SUITE.md` and `scripts/run-ui-tests.sh` covering Tablet Landscape, Phone Portrait, and Phone Landscape.

## 0.5.0 — 2026-12-19
- Migrated Android `arm64-v8a` runtime to **Qt 6.8.0 + KDE Frameworks 6.7.0** (GLES 3.0, `QJniObject`, Qt 6 `androiddeployqt`).
- Fixed Qt 6 Android resource path order (`KoResourcePaths`), stylus button fallback, `ExtractStyle` startup crash, and phone menu compositing.

## 0.4.0 — 2026-12-18
- Deduplicated recent colors (commit on release + Eyedropper debounce) (#3).
- Eliminated desktop UI flash when creating a new canvas (#4).

## 0.3.0 — 2026-12-18
- Responsive phone & small-tablet HUD layout (#1).
- Locked down desktop chrome on `Flatten Image` and Krita actions (#2).

## 0.2.0 — 2026-12-18
- Removed startup blockers (donation splash, scaling dialog, blocking autosave popup -> non-blocking Gallery banner).
- Added Custom Canvas modal, inline Resize Image/Canvas, inline Layer Rename, and unified Brush Favorites.

## 0.1.0 — 2026-12-18
- Initial Touch Studio mobile/tablet UI on Krita 6 (`krita/6.0`) with Procreate/Infinite Painter parity HUD, popovers, symmetry, 6-mode Transform, and Animation Assist.
