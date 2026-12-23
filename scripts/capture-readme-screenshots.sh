#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ADB="${ADB:-${ROOT_DIR}/android-emu/sdk/platform-tools/adb}"
OUT="${ROOT_DIR}/docs/screenshots"
PKG="org.krita.debug"
ACTIVITY="${PKG}/org.krita.android.MainActivity"

mkdir -p "${OUT}"

snap() {
    "${ADB}" exec-out screencap -p > "${OUT}/$1"
    echo "  captured $1"
}

tap() {
    "${ADB}" shell input tap "$1" "$2"
    sleep "${3:-1}"
}

swipe() {
    "${ADB}" shell input touchscreen swipe "$1" "$2" "$3" "$4" "${5:-350}"
    sleep "${6:-1}"
}

echo "==> Capturing Samsung Galaxy Tab S12 Ultra 14.6\" (2960x1848 @ 240dpi) screenshots..."
"${ADB}" shell wm size 2960x1848
"${ADB}" shell wm density 240
"${ADB}" shell pm clear "${PKG}" >/dev/null
"${ADB}" shell am start -n "${ACTIVITY}"
sleep 15

snap "tab-01-gallery.png"

# Create Canvas (+ New Canvas top-right)
tap 2805 75 3

# Draw a nice multi-stroke colorful sketch so canvas looks alive!
# Pick a nice blue/coral color first or draw crisp expressive strokes
swipe 850 520 1450 1120 350 0.5
swipe 1450 520 850 1120 350 0.5
swipe 1150 420 1150 1250 350 1
snap "tab-02-canvas-hud.png"

# Menu popover (File / Edit / View / Image / Prefs + Desktop/Tablet toggle)
tap 135 58 1
snap "tab-03-menu-file.png"
tap 135 58 1

# Tools popover (Infinite Painter-style Create / Guides / Edit / View)
tap 250 58 1
snap "tab-04-tools.png"
tap 250 58 1

# Brushes popover
tap 2165 58 1
snap "tab-05-brushes.png"
tap 2165 58 1

# Layers popover (+Layer so stack looks rich)
tap 2795 58 1
snap "tab-06-layers.png"
tap 2795 58 1

# Color Disc & Palettes popover
tap 2900 58 1
snap "tab-07-color.png"
tap 2900 58 1

# Undo History popover
tap 212 1788 1
snap "tab-08-undo-history.png"
tap 212 1788 1

# Transform 6-mode bar (Tools -> Edit tab -> Transform)
tap 250 58 1
# Edit tab (4th of 5 tabs inside 340dp popover starting at x=18px: ~x=370, y=220)
tap 370 220 1
# Transform tile (top-right inside popover: ~x=400, y=315)
tap 400 315 2
snap "tab-09-transform.png"
# Back to Brush
tap 2165 58 1

# Switch to Desktop Krita UI on the exact same Galaxy Tab S12 Ultra 2960x1848 canvas!
tap 135 58 1
# Desktop UI button inside Menu popover (right half of Tablet UI | Desktop UI segmented control: ~x=375, y=215)
tap 375 215 2
snap "tab-10-desktop-krita.png"

echo "==> Capturing Phone Portrait (1080x2410 @ 420dpi) screenshots..."
"${ADB}" shell wm size 1080x2410
"${ADB}" shell wm density 420
"${ADB}" shell pm clear "${PKG}" >/dev/null
"${ADB}" shell am start -n "${ACTIVITY}"
sleep 16

snap "phone-01-gallery.png"

# Create canvas on Phone (+ New top-right)
tap 895 95 3
swipe 240 820 840 1500 350 0.5
swipe 840 820 240 1500 350 1
snap "phone-02-canvas-hud.png"

# Phone Tools popover (Infinite Painter-style)
tap 225 85 1
snap "phone-03-tools.png"
tap 225 85 1

# Phone Layers popover
tap 915 85 1
snap "phone-04-layers.png"
tap 915 85 1

# Phone Color popover
tap 1005 85 1
snap "phone-05-color.png"
tap 1005 85 1

# Phone Vertical Side Dock (drag TopBar grip right -> snaps to Right edge!)
swipe 65 85 960 650 450 1
snap "phone-06-side-dock.png"

# Restore emulator display
"${ADB}" shell wm size reset
"${ADB}" shell wm density reset
echo "==> Done! All screenshots saved to ${OUT}"
