# Krita Mobile Touch Studio — Phase 0 Research & Architecture Plan

**Workspace root:** `/Users/andras.fulbrook-nemeshanyi/personal/krita-mobile`  
**Upstream base:** `KDE/krita` branch `krita/6.0` (cloned at `84352e6`, `6.0.6-prealpha` / `5.3.6-prealpha`; latest release tag `v6.0.5.1`)  
**Working branch:** `touch-studio/krita-6.0`  
**Target:** Android `arm64-v8a` (tablets with S Pen / Wacom EMR styluses, OpenGL ES 3.0+, API 24–36)  
**License:** GPLv3 / GPL-2.0-or-later (strictly matching upstream Krita)

---

## 0. Live Status & Session Handoff (Single Source of Truth)

> **Resume instructions:** If a session drops, read this section first, check `git status` in `src/krita/`, check `dist/latest.apk` and `build/arm64-v8a/`, and resume from the first unchecked item below.

- **Approved Build Path:** **Option A** — `krita/6.0` codebase with upstream KDE Android CI Qt 5.15 prebuilt `arm64-v8a` deps + `invent-registry.kde.org/sysadmin/ci-images/krita-android-sdk36-2204:latest` (`--platform linux/amd64`, `-u 0:0`). Qt 6 Android port deferred unless time permits after Touch Studio UI ships.
- **Key Scripts Created:**
  - `scripts/build-apk.sh [all|deps|build|apk|shell]` — host wrapper running Docker build with persistent volume mounts (`build/arm64-v8a`, `deps/arm64-v8a`, `cache/{ccache,ci-artifacts,gradle,venv}`, `tools`, `dist`).
  - `docker/container-build.sh` — in-container build driver mirroring `build-tools/ci-scripts/android.yml`.
  - `scripts/serve-apk.sh` — zero-dependency LAN HTTP server serving `dist/latest.apk` with LAN IP, SHA-256, and optional `qrencode` QR output.
- **Milestone Checklist:**
  - [x] **Phase 0:** Host/Docker audit, shallow clone of `krita/6.0`, upstream Qt6-Android & QML/Sketch/Roadmap audit, `docs/PLAN.md` approved (Option A).
  - [x] **Phase 1.1:** Pull `krita-android-sdk36-2204:latest` Docker image (`linux/amd64`).
  - [x] **Phase 1.2:** Clone `krita-deps-management` + `krita-ci-utilities` to `tools/`; write `scripts/build-apk.sh`, `docker/container-build.sh`, `scripts/serve-apk.sh`.
  - [x] **Phase 1.3:** Fetch & unpack all 61 prebuilt `arm64-v8a` Qt5 deps into `deps/arm64-v8a/` (`.deps-fetched-arm64-v8a` stamp written).
  - [x] **Phase 1.4:** Cross-compile stock `krita/6.0` for `arm64-v8a` (`scripts/build-apk.sh build`, 58m45s cold build, 2,700 units cached in `ccache`).
  - [x] **Phase 1.5:** Package APK (`scripts/build-apk.sh apk` → `dist/latest.apk`, 176 MB, debug APK signed) and verify `scripts/serve-apk.sh`. (1 small `build.gradle` `qtResPath` guard fix applied on `touch-studio/krita-6.0`).
  - [x] **Phase 2:** Minimal QML Touch Studio Overlay (`plugins/extensions/touchstudio/` — `TouchStudioController`, `TouchStudioOverlay`, `TouchStudioPlugin`, `TopBar.qml`, `SideBar.qml`, `WrenchPopover.qml`, `RestorePill.qml`, plus Android `setEdgeExclusionRect` JNI hook). Packaged to `dist/latest.apk` (177 MB) and served live on `http://192.168.0.66:8420/` via Bun portal (`scripts/serve-apk.ts`).
  - [x] **Phase 3:** Full desktop chrome replacement (`view_show_canvas_only` + deferred enforcement), Procreate-style first screen (`GalleryHome.qml` + `ModeSwitchPill.qml` Tablet/Desktop toggle on first screen), and Core QML Popovers (`LayersPopover.qml`, `BrushPopover.qml`, `ColorPopover.qml`, persistent `debug.keystore` mounted in `cache/android-home`). Packaged to `dist/latest.apk` (177 MB) and live on `http://192.168.0.66:8420/`.
  - [x] **Phase 4:** Full Actions & Universal Main Menu (`File | Edit | View | Image | Prefs` + always-available `Tablet UI | Desktop UI` toggle on Gallery, Canvas, and Desktop), `AdjustmentsPopover.qml`, `ContextToolBar.qml` (Selection/Transform/ColorDrop Fill/Crop), `AnimationBar.qml` (Play/Pause, 48-frame scrubber with active-layer keyframe markers, `+ Frame`, `Dup`, `Del`, Onion Skin, FPS, Export Video), `RadialMenu.qml` (6-slot quick pie menu), `ColorPopover.qml` (`Disc | Classic` mode), draggable + collapsible toolbars with saved positions (`Reset Toolbar Positions`), `TouchStudioImageProvider` (crisp vector HUD icons + synchronous real Krita desktop brush thumbnails + live layer thumbnails + `.kra` gallery previews), and Android app-resume lifecycle handler.
  - [x] **Emulator Visual QA & Subagent Audit (Native Apple Silicon `arm64-v8a` Android 34 `krita_tablet` AVD in `android-emu/`):**
    - Verified Gallery Home (zero crash, clean presets, `Tablet Mode | Desktop` switch).
    - Caught & fixed infinite recursion crash on `+ New Canvas` (`slotActiveToolChanged` change-check + `QScopedValueRollback` re-entrancy guard in `TouchStudioOverlay::applyState()`).
    - Caught & fixed `KisResourceModel` column mismatch (`Name` / `LargeThumbnail` + synchronous `Image` loading so 100% of brush thumbnails render crisply).
    - Caught & fixed `[Not Saved]` MDI title bar leak (hid `QMdiArea` tab/title bar for true edge-to-edge canvas).
    - Caught & fixed Desktop Mode `Menu` pill overlap (parked cleanly in empty top-right of desktop menu bar; round-trip Tablet ↔ Desktop verified with zero crashes / zero QML errors).
    - **Independent QA & Design Critic Subagent Pass:** Audited live screenshots + QML/C++; fixed all 5 P0 bugs (Blend Mode `index` shadowing in `LayersPopover`, Brush search focus/shortcut leak, Animation keyframe markers & live playback state, Smudge first-tap preset selection, Android immersive fullscreen JNI hook `reapplyFullScreen`), all 6 P1 visual polish issues (2× `RowLayout` icon sizing, `ColorPopover` swatch overflow & `Qt.colorEqual`, Classic SV reticle clamp, `WrenchPopover` offset, Desktop pill sizing), plus tap-outside-to-dismiss event filter & `Finger Painting (Touch)` toggle.
  - [x] **Phase 5 — v4 Ergonomics Redesign (Infinite Painter / Procreate Parity):**
    - **Single Unified Floating `TopBar.qml`:** Left-aligned (`Grip | Menu | Tools`) + Right-aligned (`Brush | Smudge | Eraser | Fill | Eyedropper | Size(40px) | Opacity(100%) | Layers | Color`).
    - **`ToolsPopover.qml` (Symmetry, Guides & Studio):** Infinite Painter-style `Mirror Horizontal` (`mirror_canvas_around_cursor` / `hmirror_action`), `Mirror Vertical`, `Radial Symmetry` (`KisToolMultibrush`), `Assistants & Guides`, `Wrap-Around Pattern Mode`, plus `Selection`, `Transform`, `Adjustments`, `Crop`, `Animation Assist`, `Reference Images`, `Gallery`, `Hide HUD`.
    - **Inline Brush Size & Opacity Popdowns:** `BrushSizePopover.qml` (slider + `4/15/40/120/300px` chips) and `BrushOpacityPopover.qml` (Opacity + Flow sliders + `25/50/75/100%` chips) right in the brush toolbar.
    - **Compact Draggable `BottomUndoPill.qml`:** Replaces left edge sidebar with a minimal floating bottom-left (`Grip | Undo | Redo | Radial`) pill, freeing both canvas edges.
    - **Favorite Brushes (`★`):** Star toggle on every brush card + `Favorites` category pinned at top of `BrushPopover.qml` (persisted in `kritarc`).
    - **Custom Color Palettes:** Full `Palettes` tab in `ColorPopover.qml` (`+ New`, `Del`, `+ Add Current Color`, `Remove` swatch, persisted as JSON in `kritarc`) + dedicated full-width `Disc | Classic | Palettes` tab bar.
  - [x] **Phase 6 — Native Tooling & Procreate Parity Audit + P0/P1 Upgrade (`docs/PARITY_AUDIT.md`):**
    - Audited all 12 tool IDs & 46 action IDs against Krita 6.0 and produced full Procreate vs. Krita access-path parity matrix (`docs/PARITY_AUDIT.md`).
    - Fixed dead `mirror_canvas` (and unlocked `show_brush_editor`, `recorder_record_toggle`, `recorder_export`, and 6 Transform sub-modes) via `KisKActionCollection` fallback in `TouchStudioController::findKritaAction()`.
    - Fixed Clipping Mask (`create_quick_clipping_group`) + recursive `KisGroupLayer`/`KisMask` tree rendering + `+Grp`/`+Mask`/`Select`/`Clear`/`Invert` + 20 blend modes in `LayersPopover.qml`.
    - Upgraded `ContextToolBar.qml` with all 6 Transform modes (`Free | Persp | Warp | Cage | Liquify | Mesh`), Selection `Ellipse` & `Feather`, and dedicated bars for `Multibrush`, `Assistants`, `Reference Images` (`Paste Ref`), and `Text`.
    - Added `Edit...` (`show_brush_editor`) + `Off | Basic | Weighted | Stabilizer` brush smoothing bar in `BrushPopover.qml`.
    - Expanded `AdjustmentsPopover.qml` to 14 native filters + `Filter Gallery...`, and wired Time-Lapse Recorder + Grid/Snap into `WrenchPopover.qml`.
  - [x] **Phase 7 — Startup Blocker Audit & GitHub Issues #1–#4 (`0.2.0`–`0.4.0`):**
    - Removed all 3 initial launch blockers (Android Donation splash, UI Scaling startup dialog, blocking desktop Autosave Recovery dialog -> non-blocking banner in `GalleryHome.qml`).
    - Added Touch Custom Canvas modal, inline Resize Image/Canvas, inline Unsaved-Close bar, inline Layer Rename, and unified Brush Favorites with Krita's native `My Favorites` tag.
    - Resolved GitHub Issues #1 (Phone & small-tablet responsive layout), #2 (`QEvent::Show` desktop chrome lockdown + `flattenImageDirect()`), #3 (Recent colors deduplication & commit-on-release + Eyedropper debounce), and #4 (Zero old-UI flash on new canvas creation).
  - [x] **Phase 8 — Full Qt 6.8.0 + KF 6.7.0 Android `arm64-v8a` Migration (`0.5.0`):**
    - Unpacked all 62 prebuilt Qt 6.8.0 + KF 6.7.0 Android `arm64-v8a` deps (`deps/arm64-v8a-qt6/`) + Linux x86_64 Qt 6.8.0 host tools (`deps/host-qt6/`) and compiled official Qt 6.8.0 `androiddeployqt`.
    - Ported all upstream Android C++/CMake/Java/Gradle files cleanly with `#if QT_VERSION >= QT_VERSION_CHECK(6, 0, 0)` dual-compat (`QJniObject`, `org/qtproject/qt/android/*`, GLES3 headers, FFmpeg 6/Qt 6 media encoder, `MainActivity.java` immersive `WindowInsetsController` fullscreen, `AndroidManifest.xml`, `build.gradle`).
    - Fixed critical Qt 6 Android bugs caught during 4 rounds of emulator QA (Tablet `2560×1600` + Phone `1080×2410 @ 420dpi`):
      1. `ExtractStyle.extractNativeChunkInfo20` crash -> `extract_android_style=none` in `AndroidManifest.xml`.
      2. `KoResourcePaths::getInstallationPrefix()` Qt 6 `AppDataLocation` order reversal (which prevented `kritadefault.profile`, color schemes, and fontconfig from loading -> broke canvas drawing) -> scan `AppDataLocation` entries for `share/`.
      3. `KisInputManager` Android Qt 6 `TabletPress`/`TabletRelease` `Qt::NoButton -> Qt::LeftButton` fallback.
      4. `TouchStudioOverlay` `QQuickWidget` `WA_AlwaysStackOnTop` compositing glitch when opening `WrenchPopover` over `GalleryHome` on Phone Portrait.
      5. `HIDE_SAFE_ASSERTS=ON` + `onWindowFocusChanged` immersive fullscreen lock.
    - Verified across 4 QA rounds (Tablet Landscape & Phone Portrait): cold launch, Custom Canvas modal, finger & stylus drawing, Undo/Redo, Eraser, Brush Library + Favorites + Stabilizer, Layers + Groups + live thumbnails, Color Disc recent dedup + Palettes, Flatten Image (zero desktop leak), Mirror Horizontal axis, Transform 6-mode bar, Adjustments, Animation Assist, Desktop ↔ Mobile round-trip.
  - [ ] **Future Backlog (Optional):** Floating draggable Reference Window, Brush Stabilizer fine-tune slider, Drag-from-Color-Dot ColorDrop.

---

## 1. Audit of Krita 6.0 Source & Qt6-for-Android Status

### 1.1 Critical Finding: Krita 6.0 Android Is Still Built on Qt 5.15, Not Qt 6

Per upstream `CMakeLists.txt` (lines 13–145) and the official 2026 Krita Roadmap (`krita.org/en/posts/2026/roadmap-2026/`), **Krita 5.3 and Krita 6.0 are the same codebase (`krita/6.0` branch)**:
- `BUILD_WITH_QT6=OFF` (default) produces `5.3.x` (Qt 5.15.x + KF5).
- `BUILD_WITH_QT6=ON -DALLOW_UNSTABLE=QT6` produces `6.0.x` (Qt 6 + KF6) — currently **only active in Linux CI** (`build-tools/ci-scripts/linux.yml` → `linux-build-qt6`).

**Verified Qt6-for-Android blockers in `krita/6.0` (and `master`):**
1. **Android CI uses Qt 5.15 exclusively:** `build-tools/ci-scripts/android.yml` builds every Android target (`arm64-v8a`, `armeabi-v7a`, `x86_64`) via `--platform Android/$KDECI_ANDROID_ABI/Qt5/Shared`.
2. **Stale Qt6 Android prebuilt deps:** In `teams/ci-artifacts/krita-android-arm64-v8a`, `ext_qt` and `ext_kconfig` on `transition.now/qt6` were last built **2025-02-15**, and `krita-deps-management` (`transition.now/qt6/ext_qt/CMakeLists.txt`) still has `# TODO: still need to be recovered: qtgraphicaleffects qtandroidextras` with NDK r27 patches commented out and `-no-feature-androiddeployqt` on host. By contrast, `master` (`Qt 5.15.x`) prebuilt `arm64-v8a` deps are fresh (**2026-11-25**).
3. **Hard `Qt5::AndroidExtras` & Qt5 JNI dependencies in C++:** `QtAndroidExtras` was removed in Qt 6, yet `krita/6.0` unconditionally links and includes it across 8 files:
   - `krita/CMakeLists.txt:204`, `libs/global/CMakeLists.txt:110`, `libs/ui/CMakeLists.txt:789` (`Qt5::AndroidExtras`)
   - `krita/main.cc` (`QtAndroid::requestPermissionsSync`, `QAndroidJniObject`)
   - `libs/global/KisAndroidExitInfo.cpp` (`QAndroidJniObject`, hardcoded `org/qtproject/qt5/android/QtNative`)
   - `libs/global/KisAndroidUtils.cpp` (aliases `QJniObject`, but still hardcodes `org/qtproject/qt5/android/QtNative`)
   - `libs/global/KisUsageLogger.cpp` (`<QtAndroidExtras/QtAndroid>`)
   - `libs/ui/KisAndroidDonations.cpp`, `KisAndroidFileProxy.cpp`, `KisAndroidScaling.cpp`, `libs/ui/animation/KisAndroidMediaEncoderRunnable.cpp`
4. **Gradle & `androiddeployqt` are Qt 5.15-specific:**
   - `packaging/android/apk/AndroidManifest.xml` hardcodes `org.qtproject.qt5.android.bindings.QtApplication` and `QtActivity`.
   - `packaging/android/apk/build.gradle` (AGP `8.12.0`, `buildToolsVersion 36.0.0`, `targetSdkVersion 36`, `minSdkVersion 24`, `ndkVersion 27.3.13750724` / NDK r27d) hardcodes `qt5AndroidDir` and relies on Qt 5.15's `androiddeployqt` + ECM's `create-apk` target (`krita-deps-management/tools/android-toolchain-krita.cmake`). Qt 6 requires `qtAndroidDir`, `qt_add_android_package` / updated deployment JSON, and `org.qtproject.qt.android.bindings.*`.

### 1.2 Recommended Path Decision (Requires User Approval Before Phase 1)

| Option | Stack | Pros | Cons |
| :--- | :--- | :--- | :--- |
| **Option A (Recommended)** | **`krita/6.0` codebase + upstream CI Qt 5.15 `arm64-v8a` prebuilt deps** | Bootable APK in hours; uses KDE's tested `krita-android-sdk36-2204` Docker image & prebuilt deps; Wolthera's `KisQQuickWidget` + `qmlmodules/` **already work on both Qt5 and Qt6**; fits comfortably in 73 GiB free disk. | Runs Qt 5.15 underneath (effectively Krita 5.3.6-prealpha on the `krita/6.0` tree) until upstream finishes Android Qt6. QML written with `+qt5`/`+qt6` selectors migrates cleanly later. |
| **Option B (Qt6 Port First)** | **`krita/6.0` + `BUILD_WITH_QT6=ON` + custom-built Qt6/KF6 Android** | True Qt 6.x runtime on Android from day 1. | Adds 1–2+ weeks of C++/Gradle/NDK plumbing (porting 8 JNI files, rebuilding Qt6+KF6 from source for Android, rewriting `build.gradle`/`androiddeployqt`), risks ~40+ GB extra disk on 73 GiB free. |

---

## 2. Upstream Krita Mobile, QML & Migration Work We Reuse Directly

Per the **2026 Krita Roadmap** and our audit of `src/krita` and KDE Invent MRs, we align with and reuse the following upstream foundations rather than inventing a parallel stack:

1. **Wolthera's Modern QML Infrastructure (In-Tree — Direct Reuse):**
   - `qmlmodules/widgets/KisQQuickWidget.{h,cpp}`: Sets up `QQmlEngine`, `KLocalizedContext`, `Fusion` QuickControls style, `KisSurfaceColorSpaceWrapper` (sRGB/Rec2020PQ-safe), and **`QQmlFileSelector` with `qt5`/`qt6` + `qquickwidget` selectors** — guaranteeing Qt5/Qt6 dual compatibility.
   - `qmlmodules/widgets/KisQQuickPopupWidget.{h,cpp}` + `qmlmodules/components/KisQmlPopupWidgetManager.{h,cpp}` + `PopupBase.qml`: Solves `QQuickWidget` popup clipping/focus issues. We will reuse this exact pattern for Layers, Brush Library, Color, Actions, and Adjustments popovers.
   - `qmlmodules/components/KisTheme.{h,cpp}`: Exposes Krita's active color theme and palette to QML.
   - `qmlmodules/components/TagFilterProxyModelQmlWrapper.{h,cpp}` + `ResourceView.qml` / `ResourcePopup.qml`: Directly wraps Krita's `KisTagFilterResourceProxyModel` for QML — reusable for **Brush Presets** (`ResourceType::PaintOpPresets`) and **Palettes** (`ResourceType::Palettes`).
   - `qmlmodules/components/qml/`: `DoubleSliderSpinBox`, `IntSliderSpinBox`, `SliderOverlay`, `AngleSelector`, `OptionButtonStrip`, `CurveWidget`.
   - *Known upstream caveat:* Track MR `!3016` (`dkazakov`, QML `Qt.locale()` crash workaround) and avoid `Qt.locale()` in custom QML.
2. **Timothée Giet's Krita Sketch QML Direction:**
   - Mobile/tablet QML shell built on QtQuick Controls + Krita C++ models. Our Touch Studio QML module (`qmlmodules/touchstudio/`) mirrors this architecture.
3. **Alvin Wong's OpenGL-Canvas-in-QML (Continued by Dmitry & Carsten):**
   - Upstream is investigating embedding `KisOpenGLCanvas2` directly inside a QML app (`QQuickFramebufferObject` / `QQuickRhiItem`).
   - **Our bridge strategy:** In Phases 2–3, keep native `KisOpenGLCanvas2` directly inside `KisMainWindow` (zero extra FBO copy, zero S Pen latency regression, intact HDR/OpenGL ES 3.0 pipeline) and overlay translucent `KisQQuickWidget` HUD bars + `KisQQuickPopupWidget` popovers. **Crucially**, isolate all UI state behind a single `QObject` controller facade (`KisTouchStudioController`) with zero direct `QMainWindow` coupling from QML — so when upstream lands `KisOpenGLCanvas2`-in-QML, our entire `qmlmodules/touchstudio/` UI drops straight in.
4. **Agata's Tablet UI Tweaks & Active Android MRs:**
   - Reuse existing `plugins/dockers/touchdocker/` patterns, `libs/ui/input/KisTouchGestureAction.{h,cpp}`, `libs/ui/KisAndroidScaling.{h,cpp}`, `libs/ui/KisAndroidFileProxy.{h,cpp}`, and `libs/global/KisAndroidUtils.{h,cpp}`.
   - Reference open/merged Android MRs: `!3077` (sliding edge handles on Android), `!3042` (cursor hiding workaround toggle), `!3001` (S Pen Pro Air Actions — `REMOTE_ACTION` intent already in `AndroidManifest.xml`), `!2929` (disable long-press emulation on canvas), `!2834` (Navigation Circle).
5. **Ivan's Cross-Platform Settings/Resource Sync & CI Packaging Alignment:**
   - Store Touch Studio preferences in Krita's standard `KConfig` (`kritarc` `[TouchStudio]` group) and resource tags/favorites in Krita's SQLite resource DB (`KisResourceUserOperations` / `KisFavoriteResourceManager`) so Ivan's upcoming cross-device sync covers Touch Studio automatically.
   - Keep `scripts/serve-apk.sh` decoupled from Krita's C++ tree, reading `dist/latest.apk` copied from upstream's `build-tools/ci-scripts/build-android-package.py` output (`_packaging/*.apk`).

---

## 3. Tablet UX Design (Synthesizing Procreate, HiPaint & Infinite Painter)

Designed specifically for **Android tablets with S Pen / Wacom EMR styluses** (landscape primary, portrait adaptive, >= 48dp touch targets, dark translucent HUD `rgba(22, 22, 26, 0.86)` with subtle 1px border).

### 3.1 Canvas-First HUD Layout

```
+------------------------------------------------------------------------------+
| [Gallery] [Wrench] [Adjust] [Select] [Transform]    [Brush][Smudge][Erase][Layers][●] |
+------------------------------------------------------------------------------+
|                                                                              |
|  +---+                                                                       |
|  | S |  <- Brush Size vertical slider (logarithmic, live px pill preview)    |
|  | i |                                                                       |
|  | z |                                                                       |
|  | e |                                                                       |
|  |---|                                                                       |
|  |[◉]|  <- Quick Eyedropper / Modify button (hold + drag = loupe sampler)    |
|  |---|                                                                       |
|  | O |  <- Opacity vertical slider (0–100%, live % pill)                     |
|  | p |                                                                       |
|  | a |                                                                       |
|  |---|                                                                       |
|  |[↶]|  <- Undo (tap) / Continuous undo (long-press)                         |
|  |[↷]|  <- Redo                                                              |
|  +---+                                                                       |
|                                                                              |
|                     [ FULL-SCREEN KisOpenGLCanvas2 ]                         |
|                                                                              |
|  [ Optional Phase 4: Compact Animation Assist Strip (Play | Frames | + | Onion) ] |
+------------------------------------------------------------------------------+
```

- **Left-handed / Right-handed flip:** Single toggle in Wrench → Prefs mirrors the vertical sidebar between left and right edges (Procreate/HiPaint parity).
- **Android System Gesture Exclusion:** Set `View.setSystemGestureExclusionRects()` via JNI on the vertical sidebar strip so dragging Size/Opacity never triggers Android's system Back swipe.
- **Fullscreen / Studio Toggle:** 4-finger tap (or HUD button) collapses all bars; a small unobtrusive corner pill restores them. A toggle in Wrench switches back to stock Krita Desktop UI at any time.

### 3.2 Touch & Stylus Ergonomics

| Gesture / Input | Behavior | Backend / Android Wiring |
| :--- | :--- | :--- |
| **Stylus only painting** | Palm rejection enabled by default (`TouchPainting` disabled when stylus active) | `KisConfig::disableTouchOnCanvas()` + `KisInputManager` |
| **2-finger tap** | Undo | `KisTouchGestureAction::UndoActionShortcut` |
| **3-finger tap** | Redo | `KisTouchGestureAction::RedoActionShortcut` |
| **2-finger pinch + twist** | Smooth zoom + rotate with 0°/90°/180°/270° magnetic snap & quick-pinch fit-to-screen | `KisZoomAndRotateAction` + snap threshold in Touch Studio config |
| **4-finger tap** | Toggle Canvas-Only (hide/show Touch Studio HUD) | `KisTouchGestureAction::ToggleCanvasOnlyShortcut` → `TouchStudioController` |
| **3-finger swipe down** | Quick Cut / Copy / Paste / Copy Merged / Clear Layer popover | Custom QML menu wired to `KisActionManager` (`edit_cut`, `edit_copy`, `edit_paste`, `copy_merged`, `clear`) |
| **Long-press finger (or Modify button)** | Color Eyedropper loupe (Procreate/HiPaint style split-ring old/new color) | `KisToolInvocationAction` / `KisCanvasResourceProvider::setFGColor()` |
| **S Pen hover & side button** | Live brush outline cursor on hover; side-button configurable (Eyedropper / Quick Radial Menu / Eraser toggle) | `QTabletEvent` + `MainActivity` S Pen Air Action (`REMOTE_ACTION`) |
| **Quick Menu (radial pie)** | 6-slot customizable radial menu (Clear Layer, Flip H, Alpha Lock, Merge Down, Copy, Toggle Reference) | QML `RadialMenu.qml` triggered by S Pen button or Modify tap |

### 3.3 Popovers & Drawers (All `KisQQuickPopupWidget`)

1. **Brush Library Popover (Top-Right Brush/Smudge/Eraser):**
   - Two-column layout: Left = Tag/Category list (Sketching, Inking, Paint, Airbrush, Smudge, Eraser, Favorites, Recent); Right = Brush preset stroke-preview cards.
   - Quick-tweak footer on selected preset: Size, Opacity/Flow, Spacing, Stabilizer (Weighted Smoothing).
   - Separate remembered preset per mode (**Brush**, **Smudge**, **Eraser**) — matching Procreate & Infinite Painter.
2. **Layers Popover (Top-Right Layers):**
   - Thumbnail, layer name, visibility checkbox, blend mode badge, opacity percentage.
   - Swipe-left row actions: Lock, Duplicate, Delete (Procreate pattern).
   - Tap layer row → inline action menu: Rename, Alpha Lock (also 2-finger swipe right on row), Clipping Mask (`inheritAlpha`), Reference, Merge Down, Clear, Fill.
   - Tap blend mode badge → Blend Mode list + Opacity slider.
   - Drag-and-drop reorder & group fold/unfold.
3. **Color Popover (Top-Right Color Dot):**
   - Tabs: **Disc** (HSV ring + SV triangle/square), **Classic** (SV box + H/S/V sliders), **Harmony** (Complementary / Analogous / Triadic), **Value** (Hex + RGB/HSV sliders), **Palettes** (grid swatches + Recent history strip).
   - Dragging the top-right Color Dot onto the canvas triggers **ColorDrop** (Contiguous Fill with drag-to-adjust threshold + close-gaps).
4. **Top-Left Utility Popovers (Phase 4):**
   - **Gallery:** Return to Krita Welcome / Recent Documents grid (with auto-save prompt).
   - **Actions (Wrench):** Add (Insert Photo via SAF, Reference Image), Canvas (Crop & Resize, Flip H/V, Animation Assist toggle), Share/Export (`.kra`, `.psd`, `.png`, `.jpg`, `.mp4`), Prefs (Left-Handed UI, S Pen Button, Desktop Mode switch).
   - **Adjustments:** Gaussian Blur, Hue/Saturation/Lightness, Curves, Color Balance, Liquify.
   - **Selection & Transform:** Quick bottom sub-bar for Freehand/Rect/Auto/Invert/Feather and Free/Uniform/Distort/Warp/Flip/Fit.
5. **Animation Assist Strip (Phase 4, Secondary Goal):**
   - Compact translucent bottom bar (toggled from Wrench → Canvas → Animation Assist): Play/Pause, Onion Skin toggle, FPS pill, scrollable frame thumbnails, `+ Add Frame`, `Duplicate Frame`, and video export trigger.

### 3.4 UI-to-Krita C++ Engine Mapping

| Touch Studio UI Element | Krita C++ Backend Class / API | Verified Header |
| :--- | :--- | :--- |
| HUD Shell & Desktop Mode Toggle | `KisMainWindow` (hide menubar/toolbars/dockers, attach `KisQQuickWidget` overlay) | `libs/ui/KisMainWindow.h` |
| Active Canvas & Viewport | `KisCanvas2`, `KisOpenGLCanvas2`, `KisCoordinatesConverter` | `libs/ui/canvas/kis_canvas2.h`, `libs/ui/opengl/kis_opengl_canvas2.h` |
| Brush Size / Opacity / Flow / Eraser | `KisCanvasResourceProvider` (`setSize`, `setOpacity`, `setFlow`, `setEraserMode`), `KisPaintopBox` | `libs/ui/kis_canvas_resource_provider.h`, `libs/ui/kis_paintop_box.h` |
| Brush Library & Favorites | `TagFilterProxyModelQmlWrapper` (`ResourceType::PaintOpPresets`), `KisFavoriteResourceManager` | `qmlmodules/components/TagFilterProxyModelQmlWrapper.h`, `libs/ui/kis_favorite_resource_manager.h` |
| Layers Stack & Operations | `KisNodeModel`, `KisLayerManager`, `KisNodeManager` (`addPaintLayer`, `duplicate`, `mergeLayer`, `setInheritAlpha`, `setAlphaLocked`, `compositeOpId`, `opacity`) | `libs/ui/kis_node_model.h`, `libs/ui/kis_layer_manager.h`, `libs/ui/kis_node_manager.h` |
| Color Picker & Palettes | `KisCanvasResourceProvider` (`fgColor`, `bgColor`), `KoColor`, `TagFilterProxyModelQmlWrapper` (`ResourceType::Palettes`) | `libs/ui/kis_canvas_resource_provider.h` |
| Undo / Redo / Cut / Copy / Paste | `KisActionManager` (`edit_undo`, `edit_redo`, `edit_cut`, `edit_copy`, `edit_paste`, `clear`, `mirror_canvas`) | `libs/ui/kis_action_manager.h` |
| Touch Gestures | `KisInputManager`, `KisTouchGestureAction`, `KisTouchShortcut` | `libs/ui/input/kis_input_manager.h`, `libs/ui/input/KisTouchGestureAction.h` |
| Selection & Transform | `KisSelectionManager`, `KoToolManager` (`KisToolSelectContiguous`, `KisToolTransform`, `KisToolFill`) | `libs/ui/kis_selection_manager.h` |
| Reference Images | `KisReferenceImagesLayer`, `KisReferenceImagesDecoration` | `libs/ui/flake/KisReferenceImagesLayer.h` |
| Animation Assist Strip | `KisImageAnimationInterface`, `KisAnimationFrameCache`, `KisOnionSkinCompositor`, `KisAndroidMediaEncoderRunnable` | `libs/image/kis_image_animation_interface.h`, `libs/ui/kis_animation_frame_cache.h`, `libs/image/kis_onion_skin_compositor.h`, `libs/ui/animation/KisAndroidMediaEncoderRunnable.h` |
| Android SAF & System Glue | `KisAndroidFileProxy`, `KisAndroidUtils`, `KisAndroidScaling`, `DocumentSaverService` | `libs/ui/KisAndroidFileProxy.h`, `libs/global/KisAndroidUtils.h` |

---

## 4. Clean Patch Isolation & Rebase Strategy

To keep rebasing onto future Krita 6.x releases trivial:
- **Zero scattering across Krita core:** All new Touch Studio code lives in two isolated directories:
  - `libs/ui/touchstudio/` — C++ `KisTouchStudioController` facade, `KisLayerListQmlProxy`, `KisAnimationAssistProxy`, overlay manager.
  - `qmlmodules/touchstudio/` — All QML HUD bars, sliders, popovers, radial menu, and `+qt5`/`+qt6` compatibility shims.
- **Minimal touchpoints in upstream files (< 100 LOC total):**
  1. `CMakeLists.txt` / `libs/ui/CMakeLists.txt` / `qmlmodules/CMakeLists.txt`: register `touchstudio` target/module.
  2. `libs/ui/KisMainWindow.cpp`: instantiate `KisTouchStudioOverlay` when `TouchStudioMode` is enabled (default `true` on Android).
  3. `packaging/android/apk/src/org/krita/android/MainActivity.java`: `setSystemGestureExclusionRects()` JNI hook for edge sliders.
- **Git hygiene:** Develop on a dedicated branch `touch-studio/krita-6.0` rebased cleanly on `origin/krita/6.0`.

---

## 5. Docker Build Environment & Local APK Delivery Pipeline

### 5.1 Host Machine Audit (Apple Silicon Mac)
- **CPU / RAM:** Apple M4 Pro (14 cores), 48 GiB host RAM (**~39 GiB** allocated to Docker Desktop 29.9.3, 14 vCPUs).
- **Docker:** `desktop-linux` with `linux/amd64` emulation enabled (Rosetta 2 / QEMU via Docker Desktop).
- **Disk budget (IMPORTANT):** **73 GiB free** on `/System/Volumes/Data`.
  - Upstream `krita-android-sdk36-2204` image: ~6–8 GB
  - `src/krita` (shallow clone): ~0.8 GB
  - Prebuilt `arm64-v8a` deps (`_install`): ~3–4 GB
  - Krita `_build` (Release, `KRITA_ENABLE_PCH=OFF`, `BUILD_TESTING=OFF`): ~6–8 GB
  - `ccache` capped at **8 GB** (`CCACHE_MAXSIZE=8G`)
  - **Total estimated footprint:** ~25–30 GB (safe margin on 73 GiB free; avoid building Qt6 from scratch unless freeing extra space).
- **`qrencode`:** Not currently installed on host (`serve-apk.sh` will gracefully fall back to a zero-dependency Python ASCII QR generator or direct URL printout if `qrencode` is absent, and optionally note `brew install qrencode`).

### 5.2 Docker Build Architecture
- **Base image:** `invent-registry.kde.org/sysadmin/ci-images/krita-android-sdk36-2204` run with `--platform linux/amd64` (required because upstream Android NDK r27d host binaries and KDE prebuilt tools are `x86_64`).
- **Workspace layout under `/Users/andras.fulbrook-nemeshanyi/personal/krita-mobile/`:**
  ```
  krita-mobile/
  ├── docs/PLAN.md              # This architecture plan
  ├── src/krita/                # Mounted read-write into container at /src/krita
  ├── build/arm64-v8a/          # Mounted at /wd/krita/_build (OUTSIDE /src/krita — required by androiddeployqt!)
  ├── deps/arm64-v8a/           # Mounted at /wd/krita/_install (cached KDE CI prebuilt deps)
  ├── cache/ccache/             # Mounted at /cache/ccache (CCACHE_MAXSIZE=8G)
  ├── docker/                   # Thin wrapper Dockerfile + docker-compose / run script
  ├── scripts/
  │   ├── build-apk.sh          # One-command incremental Docker build -> dist/latest.apk
  │   └── serve-apk.sh          # Zero-dependency LAN HTTP server + IP + QR code for dist/latest.apk
  └── dist/
      └── latest.apk            # Always points to newest sideloadable arm64-v8a APK
  ```
- **Crucial `androiddeployqt` rule (from `android.yml:27`):** `KDECI_WORKDIR_PATH` (`_build` and `_install`) **must** live outside the source root (`/wd/krita`), otherwise `androiddeployqt` silently skips Qt's QML modules! Our volume mounts enforce this by design.
- **Fast incremental rebuilds:** Prebuilt deps are fetched once into `deps/arm64-v8a/`; subsequent QML-only edits only re-run `cmake --install` + `create-apk` (~15–30s), and C++ edits hit `ccache`.

### 5.3 Local APK Delivery (`scripts/serve-apk.sh`)
- Implemented in Phase 1 using stdlib `python3 -m http.server` (zero external dependencies) bound to `0.0.0.0:8080`.
- Auto-detects Mac's active LAN IP (`ipconfig getifaddr en0` / `en1`), prints `http://<LAN_IP>:8080/latest.apk`, displays APK size + SHA-256 + build timestamp, and prints a terminal QR code (via `qrencode -t ANSIUTF8` if installed, or a tiny built-in fallback notice).

---

## 6. Phased Execution Roadmap (Pending Approval)

- **Phase 1 — Baseline Android APK + `serve-apk.sh`:** Verify Docker image pull, fetch `arm64-v8a` deps, cross-compile stock `krita/6.0`, output `dist/latest.apk`, ship `scripts/serve-apk.sh`. *Acceptance:* Stock Krita boots on tablet with S Pen pressure/tilt.
- **Phase 2 — Minimal QML Touch Studio Overlay:** Implement `KisTouchStudioController` + `qmlmodules/touchstudio/` overlay HUD (top bar + left/right flip vertical Size/Opacity/Eyedropper/Undo/Redo sidebar + Android edge gesture exclusion + Desktop Mode toggle). *Acceptance:* Full-screen sketching with zero desktop dialogs.
- **Phase 3 — Core Popovers & Touch Gestures:** Wire Layers, Brush Library (per-tool Brush/Smudge/Eraser memory + quick-tweaks), and Color Disc/Palettes popovers via `KisQQuickPopupWidget`; tune 2/3/4-finger gestures, pinch-rotate snap, and S Pen hover/button + radial Quick Menu. *Acceptance:* Cohesive Procreate / Infinite Painter daily driver.
- **Phase 4 — Actions, Transform/Selection, ColorDrop & Animation Assist:** Wire SAF Import/Export, Crop/Resize, Reference Window, Adjustments, Selection/Transform sub-bar, ColorDrop fill, and toggleable bottom Animation Assist strip; stress-test Android lifecycle & autosave recovery.
