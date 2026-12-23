# Krita Touch

A **Procreate / Infinite Painter-inspired mobile & tablet painting interface** built as a clean, isolated QML/C++ extension plugin (`touchstudio/`) on top of **Krita 6 (`krita/6.0`, Qt 6.8.0 + KF 6.7.0)** for Android (`arm64-v8a`) tablets and phones.

Switch seamlessly between **Tablet UI** and full **Desktop UI** from anywhere (Gallery, Canvas, or Desktop menu bar).

> **Download Prebuilt Android APK (`arm64-v8a`):** Grab the latest build from **[GitHub Releases](https://github.com/devdras/krita-mobile/releases/latest)** and tap to install on your Android tablet (or build from source below).

---

## Screenshots

| Unified Canvas HUD | Studio Tools & Live Mirror Symmetry |
| :---: | :---: |
| ![Unified Canvas HUD](docs/screenshots/01-canvas-hud.png) | ![Tools and Symmetry](docs/screenshots/02-tools-symmetry.png) |

| Brushes, ★ Favorites & Stabilizer | Layers, Masks & 20 Blend Modes |
| :---: | :---: |
| ![Brushes and Stabilizer](docs/screenshots/03-brushes-favorites-stabilizer.png) | ![Layers and Blend Modes](docs/screenshots/04-layers-masks-blends.png) |

| Color Disc & Custom Palettes | 6-Mode Transform & Liquify Bar |
| :---: | :---: |
| ![Color Disc and Palettes](docs/screenshots/05-color-disc-palettes.png) | ![Transform and Liquify](docs/screenshots/06-transform-liquify.png) |

---

## Highlights

- **Movable Floating Dock (`Top` / `Left` / `Right`):** Drag the dock grip or use `Menu → Prefs → Toolbar Dock Position` to place the toolbar horizontally at top or vertically on the left/right edge for phones, tablets, and left/right-handed artists.
- **Undo / Redo & Undo History Selector:** Compact draggable undo pill with a History selector popover to jump directly to any action in Krita's undo stack.
- **Automated UI Test Suite:** Run `./scripts/run-ui-tests.sh` (see `docs/TEST_SUITE.md`) on the Android emulator after changes to verify Tablet Landscape, Phone Portrait, and Phone Landscape workflows.
- **Changelog:** See `CHANGELOG.md` (and GitHub Release notes).
- **Symmetry, Guides & Studio Tools:** Horizontal/Vertical Mirror axes, Radial Symmetry (Multibrush), Assistants & Perspective Guides, Wrap-Around Pattern Mode, Selection (`Freehand / Rect / Ellipse / Auto / Feather`), Transform (all 6 native modes: `Free / Persp / Warp / Cage / Liquify / Mesh`), Crop, Reference Images, and Text.
- **Native Krita Tool Options Drawer:** Toggle Krita's full native `Tool Options` panel (`sharedtooldocker`) right inside Tablet Mode for deep controls (Fill threshold/close gaps, Multibrush axes, Assistant types, Reference loading, Text formatting).
- **Brush Library & Favorites:** Real Krita brush thumbnails, category filtering, search, persistent `★ Favorites`, Brush Smoothing/Stabilizer (`Off | Basic | Weighted | Stabilizer`), Flow, and 1-tap full Brush Editor.
- **Layers & Masks:** Recursive `Group` & `Mask` tree, `+Grp` / `+Mask` / `+Layer`, Alpha Lock, Quick Clipping Group, Lock, `Select Opaque / Clear / Invert`, and 20 blend modes.
- **Color Picker & Custom Palettes:** Procreate-style Color Disc, Classic SV picker, and persistent Custom Palettes (`+ New`, `Del`, `+ Add Current Color`, `Remove`).
- **Adjustments, Time-Lapse & Animation Assist:** 14 native adjustments/filters + Filter Gallery, Time-Lapse Recorder toggle/export, and toggleable bottom Animation Assist timeline bar.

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

# 2. Fetch KDE/krita (krita/6.0), krita-deps-management, apply the 3-file Android patch,
#    and sync touchstudio/ into Krita's plugin tree
./scripts/setup.sh

# 3. Cross-compile Krita 6 (Qt 6.8.0 + KF 6.7.0) + Touch Studio for Android arm64-v8a inside Docker
#    (First cold build fetches prebuilt deps and takes ~45-60 min; ccache persists for fast rebuilds)
./scripts/build-apk-qt6.sh all
# (Legacy Qt 5.15 build is also still available via ./scripts/build-apk.sh all)
```

When finished, the signed debug APK is written to:
```text
dist/latest.apk
```

### Fast Incremental Rebuilds (After Editing `touchstudio/`)
If you edit files inside `touchstudio/`, sync them and run the fast rebuild (~3–4 min):
```bash
rsync -a --delete touchstudio/ src/krita/plugins/extensions/touchstudio/
./scripts/build-apk.sh fast-touchstudio
```

> **Persistent Signing Key:** `scripts/build-apk.sh` mounts `cache/android-home` to `/root/.android` so your `debug.keystore` persists across builds and every new APK upgrades in-place on your tablet without uninstalling.

---

## 2. Install the APK on Your Android Tablet

Make sure **"Install unknown apps"** is allowed for your browser or file manager in Android Settings.

### Option A: Serve Over Local Wi-Fi (Recommended)

Start the local APK download server on your computer (both devices must be on the same Wi-Fi network):

```bash
./scripts/serve-apk.sh
```

- By default it listens on port **`8420`** (override with `PORT=9000 ./scripts/serve-apk.sh`).
- With **Bun** installed, it serves a small download portal (`http://<YOUR-LAN-IP>:8420/`) showing when the APK was last updated, file size, SHA-256, and a **Download APK** button (plus prints a QR code in the terminal if `qrencode` is installed).
- Without Bun, it automatically falls back to `python3 -m http.server` serving `http://<YOUR-LAN-IP>:8420/latest.apk`.
- Open the printed URL in your tablet's browser, tap **Download**, and tap the downloaded `.apk` to install.

> **macOS Firewall Note:** If your tablet cannot reach the Mac's LAN IP when using `python3`, macOS Application Firewall may be blocking Python. Install/use `bun` or allow incoming connections for the server binary in *System Settings → Network → Firewall*.

### Option B: Copy or Sideload `dist/latest.apk` Directly

You can transfer `dist/latest.apk` directly to your tablet without running a server:

1. **Via USB with `adb` (fastest for dev):**
   ```bash
   adb install -r dist/latest.apk
   ```
2. **Via USB File Transfer (MTP) / SD Card / Cloud Drive:**
   - Copy `dist/latest.apk` to your tablet's `Downloads` folder (using Android File Transfer / OpenMTP on macOS, File Explorer on Windows, or Google Drive / Syncthing / LocalSend).
   - Open the **Files** app on your Android tablet, tap `latest.apk`, and confirm **Install / Update**.

---

## Repository Structure

```text
krita-mobile/
├── touchstudio/                 # Isolated Krita Touch Studio C++ & QML plugin
│   ├── TouchStudioPlugin.{h,cpp}
│   ├── TouchStudioController.{h,cpp}
│   ├── TouchStudioOverlay.{h,cpp}
│   ├── TouchStudioImageProvider.{h,cpp}
│   └── qml/                     # All Touch Studio QML views & popovers
├── patches/
│   └── krita-6.0-android.patch  # Minimal 3-file upstream patch (CMake, Gradle, MainActivity JNI)
├── docker/
│   └── container-build.sh       # In-container KDE Android CI build driver
├── scripts/
│   ├── setup.sh                 # Clones Krita + deps tooling, applies patch, syncs touchstudio/
│   ├── build-apk.sh             # Docker build wrapper (all | deps | build | apk | fast-touchstudio | shell)
│   ├── serve-apk.sh             # LAN APK server launcher (Bun portal or Python 3 fallback)
│   └── serve-apk.ts             # Bun HTTP download portal
└── docs/
    ├── PLAN.md                  # Architecture plan & milestone log
    └── PARITY_AUDIT.md          # Krita native tooling & Procreate parity audit
```

---

## License

GPLv3 / GPL-2.0-or-later, matching upstream [Krita](https://invent.kde.org/graphics/krita).
