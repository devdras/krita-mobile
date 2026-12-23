# Krita Touch

A **Procreate / Infinite Painter-inspired mobile & tablet painting interface** built as a clean, isolated QML/C++ extension plugin (`touchstudio/`) on top of **Krita 6 (`krita/6.0`, Qt 6.8.0 + KF 6.7.0)** for Android (`arm64-v8a`) tablets and phones.

Switch seamlessly between **Touch UI** and full **Desktop Krita** from anywhere (Gallery, Canvas, or Desktop menu bar).

> **Download Prebuilt Android APK (`arm64-v8a`):** Grab the latest build from **[GitHub Releases](https://github.com/devdras/krita-mobile/releases/latest)** and tap to install on your Android tablet or phone (or build from source below).

---

## Desktop Krita → Krita Touch: Visual Feature Mapping

All tablet screenshots below are captured at **Samsung Galaxy Tab S12 Ultra 14.6"** resolution (`2960×1848`), placed directly beside **Desktop Krita** on the exact same canvas so you can see at a glance how every desktop menu, toolbox, and docker maps into Krita Touch.

### 1. Full Workspace (Edge-to-Edge Canvas vs Desktop Dockers)

| Desktop Krita (`2960×1848`) | Krita Touch — Galaxy Tab S12 Ultra 14.6" (`2960×1848`) |
| :---: | :---: |
| ![Desktop Krita Workspace](docs/screenshots/tab-10-desktop-krita.png) | ![Krita Touch Tablet HUD](docs/screenshots/tab-02-canvas-hud.png) |
| Menu bar, top toolbar, left toolbox, status bar, and 3 right-hand dockers take ~35% of screen area. | Edge-to-edge canvas with a single free-floating / 4-edge-snappable HUD bar (`Top / Bottom / Left / Right / Float`) and draggable Undo/History/Radial pill. |

---

### 2. Main Menu (`Menu` Button) ↔ Desktop Menu Bar (`File / Edit / View / Image / Settings`)

| Desktop Krita Menu Bar | Krita Touch `Menu` Popover |
| :---: | :---: |
| ![Desktop Menu Bar](docs/screenshots/desktop-menubar.png) | ![Krita Touch Main Menu](docs/screenshots/tab-03-menu-file.png) |
| Top `File`, `Edit`, `View`, `Image`, `Layer`, `Filter`, `Settings` dropdowns. | Unified `File \| Edit \| View \| Image \| Prefs` tabs + instant **`Tablet UI \| Desktop UI`** switcher, Save/Export (`.kra`, `.png`, `.psd`), Time-Lapse, Resize, Flatten, and Dock/Rotate layout controls. |

---

### 3. Tools & Symmetry (`Tools` Button) ↔ Desktop Left Toolbox

| Desktop Krita Toolbox | Krita Touch Infinite Painter-Style `Tools` Menu |
| :---: | :---: |
| ![Desktop Toolbox](docs/screenshots/desktop-toolbox.png) | ![Krita Touch Tools Menu](docs/screenshots/tab-04-tools.png) |
| 25+ small icon-only tools stacked down the left edge. | Organized into **`All \| Create \| Guides \| Edit \| View`** categories: Shapes (`Line`, `Rectangle`, `Ellipse`, `Curve`, `Polygon`), `Gradient`, `ColorDrop Fill`, `Enclose & Fill`, `Text`, Mirror/Radial Symmetry, Assistants, Wrap-Around, Selection, 6-mode Transform/Liquify, `Smart Patch`, Crop, Adjustments, Reference Images, and Animation Assist. |

---

### 4. Brush Library (`Brush` Button) ↔ Desktop Brush Presets Docker

| Desktop Krita Brush Presets | Krita Touch `Brushes` Popover |
| :---: | :---: |
| ![Desktop Brush Presets](docs/screenshots/desktop-brushes-docker.png) | ![Krita Touch Brushes](docs/screenshots/tab-05-brushes.png) |
| Docked preset list with separate Tool Options for smoothing/flow. | Category sidebar, real Krita brush thumbnails, instant search, persistent `★ Favorites`, built-in **Smoothing / Stabilizer** (`Off \| Basic \| Weighted \| Stabilizer`), **Flow** slider, and 1-tap full Brush Editor. |

---

### 5. Layers (`Layers` Button) ↔ Desktop Layers Docker

| Desktop Krita Layers Docker | Krita Touch `Layers` Popover |
| :---: | :---: |
| ![Desktop Layers Docker](docs/screenshots/desktop-layers-docker.png) | ![Krita Touch Layers](docs/screenshots/tab-06-layers.png) |
| Tiny desktop checkboxes, blend dropdown, and bottom icon strip. | Touch-sized layer cards with `+Grp`, `+Mask`, `+Layer`, `Dup`, `Merge`, `Up/Down`, `Del`, Alpha Lock, Clipping Group, Lock, Opacity slider, inline Rename, and 20 blend modes. |

---

### 6. Color Picker (`Color` Swatch) ↔ Desktop Advanced Color Selector

| Desktop Advanced Color Selector | Krita Touch `Color` Disc & Palettes |
| :---: | :---: |
| ![Desktop Color Selector](docs/screenshots/desktop-color-docker.png) | ![Krita Touch Color Disc](docs/screenshots/tab-07-color.png) |
| Permanently docked color triangle/wheel. | Pop-open **Disc**, **Classic SV**, and persistent **Custom Palettes** (`+ New`, `+ Add Current Color`, `Remove`) with deduplicated Recent swatches. |

---

### 7. Gallery Home, Undo History & 6-Mode Transform / Liquify (Tablet `2960×1848`)

| Gallery Home | Undo History Selector | 6-Mode Transform & Mobile Liquify |
| :---: | :---: | :---: |
| ![Tablet Gallery](docs/screenshots/tab-01-gallery.png) | ![Undo History Popover](docs/screenshots/tab-08-undo-history.png) | ![Transform Bar](docs/screenshots/tab-09-transform.png) |

---

## Mobile / Phone Experience (`1080×2410` Portrait)

Krita Touch adapts automatically to phones with camera-cutout safe area cropping, horizontally scrollable presets, compact single-row HUD, and a draggable vertical side dock.

| Gallery & Preset Strip | Canvas HUD | Vertical Side Dock |
| :---: | :---: | :---: |
| ![Phone Gallery](docs/screenshots/phone-01-gallery.png) | ![Phone Canvas HUD](docs/screenshots/phone-02-canvas-hud.png) | ![Phone Side Dock](docs/screenshots/phone-06-side-dock.png) |

| Infinite Painter Tools | Layers Popover | Color Disc |
| :---: | :---: | :---: |
| ![Phone Tools](docs/screenshots/phone-03-tools.png) | ![Phone Layers](docs/screenshots/phone-04-layers.png) | ![Phone Color](docs/screenshots/phone-05-color.png) |

---

## Highlights

- **Free-Floating & 4-Edge-Snappable Dock (`Top / Bottom / Left / Right / Float`):** Drag the toolbar grip anywhere on screen to float freely, or drag near any edge to preview a translucent blue snap zone and dock cleanly. Rotate floating toolbars (`Horizontal ↔ Vertical`) in `Menu → Prefs`.
- **Android 15/16 Camera Cutout & Gesture Clearance:** Respects front-facing camera cutouts via runtime `WindowInsets` (`displayCutout` + `statusBars`) and leaves Android's bottom recent-apps gesture bar unobstructed.
- **Undo / Redo & Undo History Selector:** Compact draggable pill with a scrollable Undo History popover to jump directly to any step in Krita's undo stack.
- **Infinite Painter-Style Tools Menu:** Categorized `All | Create | Guides | Edit | View` popover exposing Krita's native Shapes (`Line`, `Rectangle`, `Ellipse`, `Curve`, `Polygon`, `Polyline`), `Gradient`, `ColorDrop Fill`, `Enclose & Fill`, `Smart Patch`, Mirror/Radial Symmetry, Assistants, Wrap-Around Pattern, Selection, 6-mode Transform (with 10x faster mobile Liquify preview), Crop, Reference Images, Text, Adjustments, Time-Lapse, and Animation Assist.
- **Pixel-Verified Automated UI Test Suite:** Run `./scripts/run-ui-tests.sh` (see `docs/TEST_SUITE.md`) on the Android emulator to verify 25 checks across Tablet Landscape, Phone Portrait, and Phone Landscape with real pixel assertions (`scripts/verify-ui-pixels.py`).
- **Changelog:** See [`CHANGELOG.md`](CHANGELOG.md) and [GitHub Releases](https://github.com/devdras/krita-mobile/releases).

---

## Prerequisites

- **Docker** (Docker Desktop on macOS/Windows or Docker Engine on Linux — works on Apple Silicon via `--platform linux/amd64`)
- **~35–40 GB free disk space** (for Krita source, prebuilt `arm64-v8a` deps, build directory, and `ccache`)
- **Optional for Wi-Fi APK portal:** [Bun](https://bun.sh/) (recommended — serves a download web portal with timestamp & QR code) or `python3` (automatic fallback)
- **Optional for USB install:** Android `adb` (Android Platform Tools)

---

## 1. Clone, Setup & Build the APK

```bash
# 1. Clone this repository
git clone https://github.com/devdras/krita-mobile.git
cd krita-mobile

# 2. Fetch KDE/krita (krita/6.0), krita-deps-management, apply the Android patch,
#    and sync touchstudio/ into Krita's plugin tree
./scripts/setup.sh

# 3. Full cold build of Krita 6 (Qt 6.8.0 + KF 6.7.0) + Touch Studio for Android arm64-v8a
#    (First cold build fetches prebuilt deps and takes ~45-60 min; ccache + Gradle cache persist)
./scripts/build-apk-qt6.sh all
```

When finished, the signed debug APK is written to `dist/krita-touch-<version>-android-arm64-v8a.apk` and `dist/latest.apk`.

### Fast Incremental Rebuilds (~30s – 1 min!)

`build-apk-qt6.sh` preserves Gradle's `build/` cache and native libs so day-to-day rebuilds are **~9x faster**:

| What You Changed | Command | Typical Time |
| :--- | :--- | :---: |
| **QML or `touchstudio/` C++** | `rsync -a --delete touchstudio/ src/krita/plugins/extensions/touchstudio/ && ./scripts/build-apk-qt6.sh fast` | **~1 min** |
| **Android Java / XML (`MainActivity.java`, `styles.xml`)** | `./scripts/build-apk-qt6.sh fast-java` | **~30–40 sec** |
| **Krita core UI / Transform C++ (`libs/ui`, `tool_transform2`)** | `./scripts/build-apk-qt6.sh fast-touchstudio` | **~1.5–2 min** |
| **Full clean Krita + `androiddeployqt` build** | `./scripts/build-apk-qt6.sh all` | **~8–9 min** |

> **Persistent Signing Key:** `scripts/build-apk-qt6.sh` mounts `cache/android-home` to `/root/.android` so your `debug.keystore` persists across builds and every new APK upgrades in-place without uninstalling.

---

## 2. Install the APK on Your Android Tablet or Phone

Make sure **"Install unknown apps"** is allowed for your browser or file manager in Android Settings.

### Option A: Serve Over Local Wi-Fi (Recommended)

```bash
./scripts/serve-apk.sh
```

- Listens on port **`8420`** (override with `PORT=9000 ./scripts/serve-apk.sh`).
- With **Bun**, serves a download portal (`http://<YOUR-LAN-IP>:8420/`) with build timestamp, file size, SHA-256, and **Download APK** button (plus terminal QR code if `qrencode` is installed).
- Without Bun, falls back to `python3 -m http.server`.

### Option B: Copy or Sideload `dist/latest.apk` Directly

1. **Via USB with `adb` (fastest for dev):**
   ```bash
   adb install -r dist/latest.apk
   ```
2. **Via USB File Transfer / Cloud Drive / LocalSend:** Copy `dist/latest.apk` to your device's `Downloads` folder and tap to install.

---

## Repository Structure

```text
krita-mobile/
├── touchstudio/                   # Isolated Krita Touch Studio C++ & QML plugin
│   ├── TouchStudioPlugin.{h,cpp}
│   ├── TouchStudioController.{h,cpp}
│   ├── TouchStudioOverlay.{h,cpp}
│   ├── TouchStudioImageProvider.{h,cpp}
│   └── qml/                       # Touch Studio QML views, shared PopoverHost & popovers
├── patches/
│   └── krita-6.0-android.patch    # Minimal upstream Qt 6 Android & mobile-perf patch
├── docker/
│   └── container-build-qt6.sh     # In-container Qt 6 Android CI + fast incremental build driver
├── scripts/
│   ├── setup.sh                   # Clones Krita + deps tooling, applies patch, syncs touchstudio/
│   ├── build-apk-qt6.sh           # Docker build wrapper (all | fast | fast-java | fast-touchstudio | shell)
│   ├── run-ui-tests.sh            # Automated Tablet/Phone emulator UI test runner
│   ├── verify-ui-pixels.py        # Quantitative pixel assertions for UI regressions
│   ├── capture-readme-screenshots.sh # Reproducible Galaxy Tab S12 Ultra, Desktop & Phone screenshots
│   ├── release.sh                 # Publishes versioned APK + CHANGELOG notes to GitHub Releases
│   └── serve-apk.sh / .ts         # Local Wi-Fi APK download portal
└── docs/
    ├── screenshots/               # Tablet (S12 Ultra), Desktop Krita & Phone screenshots
    ├── TEST_SUITE.md              # Automated test suite specification
    ├── PLAN.md                    # Architecture plan & milestone log
    └── PARITY_AUDIT.md            # Krita native tooling & Procreate parity audit
```

---

## License

GPLv3 / GPL-2.0-or-later, matching upstream [Krita](https://invent.kde.org/graphics/krita).
