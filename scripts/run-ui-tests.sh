#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ADB="${ADB:-${ROOT_DIR}/android-emu/sdk/platform-tools/adb}"
APK="${APK:-${ROOT_DIR}/dist/latest.apk}"
PKG="org.krita.debug"
ACTIVITY="${PKG}/org.krita.android.MainActivity"

SKIP_INSTALL=0
SUITE="all" # all | tablet | phone | landscape

while [[ $# -gt 0 ]]; do
    case "$1" in
        --skip-install) SKIP_INSTALL=1; shift ;;
        --suite) SUITE="${2:-all}"; shift 2 ;;
        *) echo "Unknown arg: $1" >&2; exit 2 ;;
    esac
done

if [[ ! -x "${ADB}" ]]; then
    echo "ERROR: adb not found at ${ADB}" >&2
    exit 1
fi

if ! "${ADB}" get-state >/dev/null 2>&1; then
    echo "ERROR: No Android emulator/device connected. Boot krita_tablet emulator first." >&2
    exit 1
fi

STAMP="$(date +%Y%m%d-%H%M%S)"
OUT_DIR="${ROOT_DIR}/test-results/${STAMP}"
mkdir -p "${OUT_DIR}"
REPORT="${OUT_DIR}/REPORT.md"

PASS_COUNT=0
FAIL_COUNT=0

log_step() { echo "==> $*"; }

record_result() {
    local id="$1" name="$2" status="$3" detail="$4"
    if [[ "${status}" == "PASS" ]]; then
        PASS_COUNT=$((PASS_COUNT + 1))
        echo "  [PASS] ${id}: ${name} — ${detail}"
    else
        FAIL_COUNT=$((FAIL_COUNT + 1))
        echo "  [FAIL] ${id}: ${name} — ${detail}"
    fi
    echo "| \`${id}\` | ${name} | **${status}** | ${detail} |" >> "${REPORT}"
}

snap() {
    local file="${OUT_DIR}/$1.png"
    "${ADB}" exec-out screencap -p > "${file}"
}

tap() {
    "${ADB}" shell input tap "$1" "$2"
    sleep "${3:-1}"
}

swipe() {
    "${ADB}" shell input touchscreen swipe "$1" "$2" "$3" "$4" "${5:-350}"
    sleep "${6:-1}"
}

check_alive_and_logs() {
    local id="$1" name="$2"
    local pid
    pid="$("${ADB}" shell pidof "${PKG}" 2>/dev/null | tr -d '\r' || true)"
    if [[ -z "${pid}" ]]; then
        record_result "${id}" "${name}" "FAIL" "Process ${PKG} crashed / not running"
        return 1
    fi
    local errs
    errs="$("${ADB}" logcat -d | grep -iE "FATAL EXCEPTION|SIGSEGV|SIGABRT|TouchStudio.*Error|qrc:/touchstudio/.*Error" | tail -n 5 || true)"
    if [[ -n "${errs}" ]]; then
        record_result "${id}" "${name}" "FAIL" "Logcat error: ${errs//$'\n'/ ; }"
        return 1
    fi
    record_result "${id}" "${name}" "PASS" "PID ${pid}, zero fatal/QML errors"
    return 0
}

files_differ() {
    local f1="${OUT_DIR}/$1.png" f2="${OUT_DIR}/$2.png"
    ! cmp -s "${f1}" "${f2}"
}

VERIFY_PY="${ROOT_DIR}/scripts/verify-ui-pixels.py"

run_pixel_check() {
    local id="$1" name="$2" check="$3"
    shift 3
    local out
    if out="$(python3 "${VERIFY_PY}" "${check}" "$@" 2>&1)"; then
        check_alive_and_logs "${id}" "${name} (${out})"
    else
        record_result "${id}" "${name}" "FAIL" "${out//$'\n'/ ; }"
        return 1
    fi
}

# Initialize report
cat > "${REPORT}" <<EOF
# Krita Touch UI Test Report (${STAMP})

- **APK:** \`${APK}\`
- **Suite:** \`${SUITE}\`

| ID | Test | Status | Notes |
| :--- | :--- | :--- | :--- |
EOF

if [[ "${SKIP_INSTALL}" -eq 0 ]]; then
    log_step "Installing ${APK}..."
    "${ADB}" install -r "${APK}"
fi

# ==============================================================================
# SUITE A: TABLET LANDSCAPE (2560x1600 @ 320dpi)
# ==============================================================================
if [[ "${SUITE}" == "all" || "${SUITE}" == "tablet" ]]; then
    log_step "SUITE A: Tablet Landscape (2560x1600 @ 320dpi)"
    "${ADB}" shell wm size reset
    "${ADB}" shell wm density reset
    "${ADB}" shell am force-stop "${PKG}"
    "${ADB}" logcat -c
    "${ADB}" shell am start -n "${ACTIVITY}"
    sleep 1
    snap "T01_splash"
    sleep 12
    snap "T01_gallery"
    check_alive_and_logs "T01" "Tablet cold launch + splash + Gallery"

    # T02: Create Canvas directly via top-right "+ New Canvas" (position never shifts even if autosave banner is shown)
    tap 2350 110 3
    snap "T02_canvas_blank"
    check_alive_and_logs "T02" "Create Canvas from Gallery Home"

    # T03: Finger brush drawing + pixel diff verification
    swipe 650 500 1550 1000 350 1
    snap "T03_after_stroke1"
    if files_differ "T02_canvas_blank" "T03_after_stroke1"; then
        check_alive_and_logs "T03" "Finger brush stroke renders on canvas"
    else
        record_result "T03" "Finger brush stroke renders on canvas" "FAIL" "Canvas screenshot unchanged after stroke"
    fi

    # T04: Size & Opacity popdowns
    tap 2060 80 1
    snap "T04_size_popdown"
    tap 2060 80 1
    tap 2210 80 1
    snap "T04_opacity_popdown"
    tap 2210 80 1
    check_alive_and_logs "T04" "Brush Size & Opacity popdowns"

    # T05: Color Picker Disc drag + Palettes tab
    tap 2480 80 1
    swipe 2150 560 2270 460 300 1
    snap "T05_color_disc"
    tap 2400 300 1
    snap "T05_color_palettes"
    tap 2480 80 1
    check_alive_and_logs "T05" "Color Disc recent dedup & Palettes"

    # T06: 2nd stroke -> Undo History Popover -> jump back to earlier step
    swipe 650 1000 1550 500 350 1
    snap "T06_two_strokes"
    # History clock button on BottomUndoPill (x=270, y=1525)
    tap 270 1525 1
    snap "T06_undo_history_open"
    # Tap 2nd entry in list to jump back 1 step (x=200, y=1060)
    tap 200 1060 1
    snap "T06_undo_history_jumped"
    tap 270 1525 1
    check_alive_and_logs "T06" "Undo History selector popover (#9)"

    # T07: Brush Library (Favorites + Stabilizer)
    tap 1555 80 1
    tap 1690 390 1
    tap 2210 1120 1
    snap "T07_brushes_favs"
    tap 1555 80 1
    check_alive_and_logs "T07" "Brush Library, Favorites & Stabilizer"

    # T08: Smudge, Eraser, Fill, Eyedropper
    tap 1675 80 1
    tap 1755 80 1
    tap 1835 80 1
    snap "T08_fill_bar"
    tap 1915 80 1
    tap 1555 80 1
    check_alive_and_logs "T08" "Smudge, Eraser, Fill & Eyedropper tools"

    # T09: Layers (+Layer, +Grp)
    tap 2355 80 1
    tap 2395 200 1
    tap 2165 200 1
    snap "T09_layers_stack"
    tap 2355 80 1
    check_alive_and_logs "T09" "Layers +Layer & +Grp stack"

    # T10: Infinite Painter-style Tools Popover (Create / Guides / Edit / View)
    tap 305 80 1
    snap "T10_tools_popover"
    # Guides tab -> Mirror Horizontal
    tap 370 295 1
    tap 220 420 1
    tap 305 80 1
    snap "T10_mirror_h"
    # Edit tab -> Transform 6-mode
    tap 305 80 1
    tap 505 295 1
    tap 530 420 2
    snap "T10_transform_6mode"
    tap 1800 1520 1
    # Edit tab -> Adjustments
    tap 305 80 1
    tap 505 295 1
    tap 220 620 1
    snap "T10_adjustments"
    # View tab -> Animation Assist on & off
    tap 305 80 1
    tap 640 295 1
    tap 530 420 1
    snap "T10_animation_bar"
    tap 305 80 1
    tap 640 295 1
    tap 530 420 1
    # Turn off Mirror H
    tap 305 80 1
    tap 370 295 1
    tap 220 420 1
    tap 305 80 1
    check_alive_and_logs "T10" "Infinite Painter Tools (Create/Guides/Edit/View), Transform, Animation"

    # T11: Movable Dock (Left -> Tools -> Right -> Top)
    tap 160 80 1
    # Prefs tab (x=555, y=400)
    tap 555 400 1
    snap "T11_menu_prefs"
    # Tap "Left" dock button in 5-way Top|Bottom|Left|Right|Float segmented bar (x=335, y=645)
    tap 335 645 1
    tap 80 170 1
    snap "T11_dock_left"
    # Open Tools on Left Dock (x=80, y=260)
    tap 80 260 1
    snap "T11_dock_left_tools"
    tap 80 260 1
    # Open Menu on Left Dock (x=80, y=170) -> Right (x=585, y=645)
    tap 80 170 1
    tap 585 645 1
    tap 2480 170 1
    snap "T11_dock_right"
    # Switch back to Top via Menu on Right Dock (x=1875, y=645)
    tap 2480 170 1
    tap 1875 645 1
    tap 160 80 1
    snap "T11_dock_top_restored"
    check_alive_and_logs "T11" "Movable Dock Top / Bottom / Left / Right / Float (#18)"

    # T12: Flatten Image + Desktop UI round-trip
    tap 160 80 1
    tap 445 400 1
    tap 300 1020 2
    snap "T12_after_flatten"
    tap 160 80 1
    tap 470 300 2
    snap "T12_desktop_mode"
    tap 2440 35 1
    tap 2070 300 2
    snap "T12_back_to_touch"
    check_alive_and_logs "T12" "Flatten Image & Desktop <-> Touch round-trip"
fi

# ==============================================================================
# SUITE B: PHONE PORTRAIT (1080x2410 @ 420dpi)
# ==============================================================================
if [[ "${SUITE}" == "all" || "${SUITE}" == "phone" ]]; then
    log_step "SUITE B: Phone Portrait (1080x2410 @ 420dpi)"
    "${ADB}" shell wm size 1080x2410
    "${ADB}" shell wm density 420
    "${ADB}" shell pm clear "${PKG}" >/dev/null
    "${ADB}" logcat -c
    "${ADB}" shell am start -n "${ACTIVITY}"
    sleep 16
    # P01: Smooth horizontal scroll on Quick Start Canvas presets (#13)
    snap "P01_phone_gallery_before_scroll"
    swipe 920 500 120 500 400 1
    snap "P01_phone_gallery_after_scroll"
    run_pixel_check "P01" "Phone Gallery horizontal preset scroll (#13)" \
        preset_scrolled "${OUT_DIR}/P01_phone_gallery_before_scroll.png" "${OUT_DIR}/P01_phone_gallery_after_scroll.png" || true

    # P02: Menu over Gallery Home
    tap 100 95 1
    snap "P02_phone_menu_over_gallery"
    tap 100 95 1
    check_alive_and_logs "P02" "Phone Menu over Gallery Home"

    # P03: New Canvas + rounded corner cleanliness (#17)
    tap 895 95 3
    snap "P03_phone_canvas_blank"
    run_pixel_check "P03" "Rounded HUD panels have zero square corner background (#17)" \
        clean_corners "${OUT_DIR}/P03_phone_canvas_blank.png" || true

    # P04: Drag TopBar down & back up -> assert ZERO ghost artifact lines (#12)
    # Grip on 1080x2410 @ 420dpi (dpr=2.625): x ~ 65, y ~ 85
    swipe 65 85 65 650 400 1
    snap "P04_topbar_moved_mid"
    swipe 65 650 65 85 400 1
    snap "P04_topbar_moved_back"
    run_pixel_check "P04" "Zero artifact ghost lines after dragging TopBar (#12)" \
        no_drag_artifacts "${OUT_DIR}/P04_topbar_moved_back.png" || true

    # P05: Free-float middle + Drag-snap TopBar to Right -> Left -> Bottom -> Top (#14, #18)
    # Drag right edge -> snap to Right
    swipe 65 85 960 650 450 1
    snap "P05_dock_right"
    run_pixel_check "P05a" "Drag-snap TopBar to Right edge (#14, #18)" \
        dock_snapped "${OUT_DIR}/P05_dock_right.png" right || true

    # Right dock grip (x ~ 990, y ~ 75) -> drag across to Left edge (x ~ 20, y ~ 650)
    swipe 990 75 20 650 450 1
    snap "P05_dock_left"
    run_pixel_check "P05b" "Drag-snap TopBar to Left edge (#14, #18)" \
        dock_snapped "${OUT_DIR}/P05_dock_left.png" left || true

    # Left dock grip (x ~ 90, y ~ 75) -> drag down to Bottom edge (x ~ 540, y ~ 2320)
    swipe 90 75 540 2320 500 1
    snap "P05_dock_bottom"
    run_pixel_check "P05c" "Drag-snap TopBar to Bottom edge (#14, #18)" \
        dock_snapped "${OUT_DIR}/P05_dock_bottom.png" bottom || true

    # Bottom dock grip (x ~ 65, y ~ 2265) -> drag up to Top edge (x ~ 65, y ~ 60)
    swipe 65 2265 65 60 500 1
    snap "P05_dock_top"
    run_pixel_check "P05d" "Drag-snap TopBar back to Top edge (#14, #18)" \
        dock_snapped "${OUT_DIR}/P05_dock_top.png" top || true

    # P06: Grab & drag Undo Pill + bottom Android gesture bar clearance (#15)
    snap "P06_undo_before_drag"
    # Undo Pill grip at bottom-left above gesture bar: x ~ 75, y ~ 2280 -> drag up-right to (550, 1750)
    swipe 75 2280 550 1750 450 1
    snap "P06_undo_after_drag"
    run_pixel_check "P06" "Undo Pill grip drag & Android bottom-bar clearance (#15)" \
        undo_pill_moved "${OUT_DIR}/P06_undo_before_drag.png" "${OUT_DIR}/P06_undo_after_drag.png" || true

    # P07: Finger stroke + Tools Popover real pixel render + interaction (#16)
    swipe 200 750 880 1550 350 1
    snap "P07_phone_before_tools"
    # Tap Tools icon (4-squares on TopBar, x ~ 225, y ~ 85)
    tap 225 85 1
    snap "P07_phone_tools_popover"
    run_pixel_check "P07" "Phone Tools Popover opens cleanly without freeze (#16)" \
        popover_rendered "${OUT_DIR}/P07_phone_before_tools.png" "${OUT_DIR}/P07_phone_tools_popover.png" || true
    # Close Tools, open Layers & Color to verify shared PopoverHost switches cleanly
    tap 225 85 1
    tap 915 85 1
    snap "P07_phone_layers_popover"
    tap 915 85 1
    tap 1005 85 1
    snap "P07_phone_color_popover"
    tap 1005 85 1
    check_alive_and_logs "P07b" "Phone shared PopoverHost switching (Tools/Layers/Color)"

    # P08: Infinite Painter Tools (Create -> Line, Edit -> Selection / Transform / Liquify)
    tap 225 85 1
    # Tap Create tab (x ~ 340, y ~ 310) -> Line (top-left, x ~ 290, y ~ 460)
    tap 340 310 1
    tap 290 460 1
    snap "P08_shape_context_bar"
    # Open Tools -> Edit tab (x ~ 730, y ~ 310) -> Selection (top-left, x ~ 290, y ~ 460)
    tap 225 85 1
    tap 730 310 1
    tap 290 460 1
    swipe 250 750 800 1150 350 1
    snap "P08_selection_no_desktop_bar"
    # Open Tools -> Edit tab -> Transform (top-right, x ~ 780, y ~ 460) -> Liquify drag (#20)
    tap 225 85 1
    tap 730 310 1
    tap 780 460 2
    snap "P08_transform_bar"
    tap 620 2120 1
    swipe 300 900 750 1250 350 1
    snap "P08_after_liquify_drag"
    tap 445 85 1
    check_alive_and_logs "P08" "Infinite Painter Tools (Shapes/Selection/Liquify) & no desktop selection bar"
fi

# ==============================================================================
# SUITE C: PHONE LANDSCAPE (2410x1080 @ 420dpi)
# ==============================================================================
if [[ "${SUITE}" == "all" || "${SUITE}" == "landscape" ]]; then
    log_step "SUITE C: Phone Landscape (2410x1080 @ 420dpi)"
    "${ADB}" shell wm size 2410x1080
    "${ADB}" shell wm density 420
    sleep 2
    snap "L01_phone_landscape_canvas"
    check_alive_and_logs "L01" "Phone Landscape canvas layout"
fi

# Always restore tablet resolution
"${ADB}" shell wm size reset
"${ADB}" shell wm density reset

echo "" >> "${REPORT}"
echo "**Summary:** ${PASS_COUNT} passed, ${FAIL_COUNT} failed." >> "${REPORT}"

echo ""
echo "========================================"
echo "  KRITA TOUCH UI TEST SUITE COMPLETE"
echo "  Passed: ${PASS_COUNT}   Failed: ${FAIL_COUNT}"
echo "  Report: ${REPORT}"
echo "========================================"

[[ "${FAIL_COUNT}" -eq 0 ]]
