# Changelog

## 0.16.0 — 2026-12-23
- **Full Tool Audit & Procreate / Infinite Painter / Clip Studio Touch Ergonomics:**
  - **Bezier Curve, Polygon, Polyline & Crop 1-Tap Commit:** Added `Apply` (`requestStrokeEnd` + `explicitUserStrokeEndRequest`), `Undo Pt`, and `Cancel` touch chips directly to `ContextToolBar` so multi-point shapes and Crop work cleanly without a keyboard.
  - **Fixed Eraser Mode Leak & Vector-Layer Trap:** Selecting any Create/Fill/Symmetry tool now exits Eraser mode (`setEraserMode(false)`), and selecting Brush/Smudge/Eraser/Fill/Shapes while on a Vector/Text or Group layer auto-switches to the nearest paint layer.
  - **Selection Power Bar:** Added `Poly` & `Color` selection tools, `Replace | +Add | −Sub` boolean mode chips with active highlights, plus 1-tap `Transform`, `Fill`, `Copy`, `Cut`, and `Paste`.
  - **Transform, Symmetry & Guides Upgrades:** Added active mode highlighting + `Apply`/`Cancel` chips for Transform, `Mirror H`/`Mirror V` toggles on Radial Symmetry, and 1-tap `Snap` toggle on Assistants & Guides.
  - **Eyedropper Auto-Return & Polish:** Sampling on canvas now auto-returns to the previous drawing tool after a 260ms drag-preview debounce; native `Tool Options` clears the top bar; immersive fullscreen automatically re-applies after the Android Text keyboard closes.

## 0.15.0 — 2026-12-23
- **Native Android `MotionEvent` Pinch-to-Zoom, Pan & Rotate:**
  - Completely bypassed Qt 6.8.0 Android's `QTouchEvent` layer by intercepting raw 2-finger hardware `MotionEvent`s directly in `MainActivity.dispatchTouchEvent` and feeding mutex-coalesced 120Hz → 60fps zoom, midpoint pan, 6°-deadzone rotation (with 45° snap), 2-finger tap Undo, and 3-finger tap Redo straight to `KisCanvasController` via JNI. Works identically in both Tablet Mode and Desktop Mode while passing 1-finger and stylus/S Pen straight through to Qt.
- **Fixed Frozen Panel Buttons After App Switching / Pinch:**
  - Worked around Qt 6.8.0 Android's `ACTION_CANCEL` bug (which left internal mouse/touch state stuck pressed after Android's app-switcher swipe gesture) by converting `ACTION_CANCEL` into a clean off-screen `SOURCE_TOUCHSCREEN` `ACTION_UP` (aborting cleanly in `KisInputManager` with zero stray dots) and releasing any stuck `QQuickWindow` mouse grabber on `ApplicationActive`.
- **Fixed Desktop Mode Restore:**
  - Fixed `TouchStudioOverlay` capturing `isVisible()` before window show, removed out-of-sync `view_show_canvas_only` toggling, self-healed persisted `CanvasOnlyActive`/`MenuBar=Disabled`/`StatusBar=Disabled` in `kritarc`, and hid/restored canvas scrollbars cleanly so switching to **Desktop UI** restores the full Krita menu bar, toolbars, dockers, and status bar.

## 0.14.0 — 2026-12-23
- **Direct Android 2-Finger Pinch-to-Zoom, Pan & Rotate Engine:**
  - Replaced Krita's multi-variable `KisShortcutMatcher` pinch routing on Android with a clean, zero-dependency 3-state handler (`Idle → Armed → Active/Paused`) directly in `KisInputManager` using Qt 6 native `touchEvent->points()`.
  - Completely bypasses `touchHoldTimer`, `matchingIteration`, `maxTouchPoints`, and deprecated `startPos()`, making 2-finger pinch-zoom, midpoint pan, 5°-deadzone rotation, finger replant, and 2-finger tap Undo 100% deterministic regardless of Finger Painting ON/OFF or finger landing order.
  - Reverted `kis_shortcut_matcher.cpp`, `kis_touch_shortcut.cpp`, and `kis_zoom_and_rotate_action.cpp` back to clean upstream Krita 6.

## 0.13.1 — 2026-12-23
- **Fixed Remaining Intermittent Pinch-to-Zoom Drops:**
  - Reset `moveEventCompressor` when a 2nd finger cancels a 1-finger stroke or touch-hold buffer so stale queued 1-finger `TouchUpdate` events can never abort an active 2-finger pinch.
  - Force-cleaned any leftover `touchShortcut` / `runningShortcut` on `TouchBegin` and force-ended any active `runningShortcut` whenever 2 fingers drag (with crisp `4px` threshold).

## 0.13.0 — 2026-12-23
- **Overhauled Android Multi-Touch Pinch-to-Zoom, Pan & Rotate (Krita 5.2 Parity + Procreate Smoothness):**
  - Eliminated Qt 6 Android synthetic mouse leaks during touch gestures when Finger Painting is OFF (`blockMouseEvents()` + always accepting `TouchBegin`/`TouchUpdate`/`TouchEnd` on Android).
  - Discarded stale 1-finger `touchHoldTimer` buffered events as soon as a 2nd finger lands, removing the timing-window inconsistency.
  - Counted only active (non-released) touch points in `KisShortcutMatcher` and `KisTouchShortcut` and removed `maxTouchPoints` lockout so lifting/replanting a finger or brief 3-finger palm grazes never kill pinch-to-zoom.
  - Tracked active finger IDs in `KisZoomAndRotateAction` for zero-jump finger replants, added a 5° initial rotation deadzone so pure pinch/pan stays rock-steady, and skipped `rotateCanvas()` when rotation is zero.
  - Guarded `KisFloatingMessage::setWindowOpacity()` on Android to eliminate 60fps window-opacity warnings and UI-thread stalls during zoom/rotate.

## 0.12.0 — 2026-12-23
- **Procreate/Infinite Painter-Grade Pinch-to-Zoom & 2-Finger Pan:**
  - Yield 1-finger touch-hold (`isTouchHeld`) immediately whenever a 2nd finger lands (eliminates the "time limit" lockout).
  - Reduced 2-finger drag detection threshold to `4px` and max wait to `3` frames (down from `10`) for instant gesture response.
  - Anchored `KisZoomAndRotateAction` zoom, pan, and rotation to the **2-finger midpoint** `(p0 + p1) / 2` instead of Finger 0, initialized distance/angle on `begin()`, and clamped scale glitch spikes.
- **Fast Incremental Build Fix:** Prevented `fast` / `fast-touchstudio` Gradle repackaging from overwriting `androiddeployqt`'s expanded `AndroidManifest.xml`.

## 0.11.0 — 2026-12-23
- **Android 15/16 Camera Cutout Safe Area:** Attached runtime `WindowInsets` listener on `android.R.id.content` (avoiding `QtActivity`'s `decorView` overwrite) reading `displayCutout()` + `statusBars()`/`navigationBars()` and physically padding the Qt root viewport with a `#000000` black bezel below the front-facing camera cutout on devices where API 35/36 enforces edge-to-edge (#24).

## 0.10.0 — 2026-12-23
- **Infinite Painter-Style Tools Menu:** Reorganized `Tools` with category tabs (`All | Create | Guides | Edit | View`) covering `CREATE`, `GUIDES & SYMMETRY`, `EDIT & TRANSFORM`, and `VIEW & STUDIO`.
- **Exposed Native Krita Tools:** Added **Line**, **Rectangle**, **Ellipse**, **Curve (Bezier)**, **Polygon**, **Polyline**, **Gradient**, **Enclose & Fill**, and **Smart Patch** (content-aware remove) directly to the Tools menu.
- **1-Tap Tool Context Bars:** Added bottom switcher bars for Shapes (`Line | Rect | Ellipse | Curve | Polygon | Polyline | Options | Done`), `Gradient`, `Enclose & Fill`, and `Smart Patch`.

## 0.9.0 — 2026-12-23
- **Fixed Pinch-to-Zoom & 2-Finger Pan Regression:** Cancels premature 1-finger touch stroke and hands off cleanly to 2-finger pinch/zoom/pan whenever a 2nd finger lands, plus raised Android 1-finger stroke start slop from `1px` to `6px` to ignore micro-jitter (#21).
- **Smooth Anti-Aliased Panel Corners:** Disconnected `KisQQuickWidget::updatePaletteFromConfig` from resetting `clearColor` to opaque gray and removed the jagged 1-bit `QWidget::setMask`, restoring silky-smooth native OpenGL rounded corners (#22).
- **Cropped App Below Camera Cutout:** Added `res/values-v28/styles.xml` (`windowLayoutInDisplayCutoutMode = never`, black status/nav bars) and `setDecorFitsSystemWindows(true)` in `MainActivity` so Android crops the viewport cleanly below the front-facing camera (#23).

## 0.8.0 — 2026-12-23
- **Free-Floating Toolbar + Live Snap Preview + Rotate:** Toolbar now floats freely wherever dropped unless dragged into a `Top / Bottom / Left / Right` edge snap zone, showing a translucent blue edge-snap preview highlight while dragging. Added `Float` and `Rotate Floating Toolbar` (`Horizontal` ↔ `Vertical`) in `Menu → Prefs` (#18).
- **Camera Cutout Exclusion:** Set `LAYOUT_IN_DISPLAY_CUTOUT_MODE_NEVER` in Android `MainActivity` so the app viewport excludes the camera punch-hole/notch area (#18).
- **Clean Selection & Context Bar:** Disabled Krita's desktop floating Selection Action Bar in Touch Studio Mode and refined `ContextToolBar` into a full-width, single-border horizontally scrollable pill (#19).
- **10x Faster Mobile Liquify:** Capped live interactive Liquify preview warp to `<= 512px` on Android (`Qt::FastTransformation`), throttled drag redraws to ~30fps, and deferred full-resolution stroke recalculation until finger lift while preserving 100% lossless final output (#20).

## 0.7.0 — 2026-12-23
- **Fixed Tools Popover Freeze on Mobile:** Collapsed 10 separate popover `QQuickWidget`s into a single shared `PopoverHost` (`17 -> 8` widgets/FBOs) and removed the `WA_AcceptTouchEvents` override that broke Qt 6 Android touch release (#16).
- **Clean Rounded HUD Corners:** Applied rounded-rect `QWidget::setMask` + `WA_NoSystemBackground` + 8-bit alpha format so dark square widget backgrounds never show behind rounded panels (#17).
- **Eliminated Menu Drag Ghost Lines:** Forced OpenGL canvas repaint behind moved overlays on every geometry update (#12).
- **Smooth Gallery Preset Scroll:** Single stationary `MouseArea` with explicit content width plus live `QQuickWindow::afterAnimating` repaint flush so horizontal preset scrolling renders smoothly with zero stuck highlight (#13).
- **4-Edge Toolbar Snapping (`Top` / `Bottom` / `Left` / `Right`):** Added Bottom dock support, wider drag grip, and directional drag-snap to all 4 edges (#14).
- **Draggable Undo Pill & Android Bottom Gesture Clearance:** Fixed Undo pill 1:1 grip dragging, raised default bottom margin above Android's gesture bar, and removed bottom-edge system gesture exclusion so recent-apps swipes work normally (#15).
- **Pixel-Verified Automated UI Tests:** Added `scripts/verify-ui-pixels.py` asserting real pixel outcomes for scroll movement, corner cleanliness, ghost lines, 4-edge dock snapping, Undo pill drag, and popover rendering (`24/24` passing).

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
