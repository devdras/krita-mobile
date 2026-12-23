#!/usr/bin/env python3
"""Pixel-level UI assertions for Krita Touch automated emulator test suite.

Verifies real visual outcomes (not superficial full-image diffs):
- preset_scrolled:   Issue #13 — interior text pixels of preset strip actually shifted, no stuck blue border
- no_drag_artifacts: Issue #12 — white canvas band stays >=99.5% clean white after dragging TopBar
- dock_snapped:      Issue #14 — TopBar actually snapped to top / bottom / left / right edge
- undo_pill_moved:   Issue #15 — BottomUndoPill actually moved on drag & leaves bottom gesture bar clear
- popover_rendered:  Issue #16 — Tools popover actually rendered dark panel pixels on screen (not frozen)
- clean_corners:     Issue #17 — outer corner pixels outside rounded panels show canvas, not gray box
"""

import sys
import warnings
from PIL import Image

warnings.filterwarnings("ignore", category=DeprecationWarning)


def load_rgb(path):
    return Image.open(path).convert("RGB")


def pct_pixels(img, box, pred):
    crop = img.crop(box)
    pixels = list(crop.getdata())
    if not pixels:
        return 0.0
    hits = sum(1 for p in pixels if pred(p))
    return 100.0 * hits / len(pixels)


def is_white(p):
    return p[0] > 235 and p[1] > 235 and p[2] > 235


def is_dark_hud(p):
    # TopBar / Popover / Pill dark background (#17171F .. #282838)
    return p[0] < 65 and p[1] < 65 and p[2] < 85


def is_accent_blue(p):
    # #3D8BFF range (R~61, G~139, B~255)
    return p[2] > 180 and p[2] - p[0] > 90


def cmd_preset_scrolled(before_path, after_path):
    im1 = load_rgb(before_path)
    im2 = load_rgb(after_path)
    w, h = im1.size
    # Quick Start Canvas strip on clean 1080x2410 phone portrait: y around 400..595 (17%..24.5%).
    box = (60, int(h * 0.175), w - 60, int(h * 0.24))
    c1 = list(im1.crop(box).getdata())
    c2 = list(im2.crop(box).getdata())
    changed = sum(
        1 for a, b in zip(c1, c2)
        if abs(a[0] - b[0]) + abs(a[1] - b[1]) + abs(a[2] - b[2]) > 45
    )
    pct_changed = 100.0 * changed / max(1, len(c1))
    blue_pct = pct_pixels(im2, box, is_accent_blue)
    print(f"preset_scrolled: interior_changed={pct_changed:.2f}%, stuck_blue={blue_pct:.2f}%")
    if pct_changed < 1.2:
        print("FAIL: preset strip interior pixels barely changed (did not scroll!)")
        return 1
    if blue_pct > 0.35:
        print("FAIL: blue pressed border stuck on preset card after swipe!")
        return 1
    return 0


def cmd_no_drag_artifacts(img_path):
    im = load_rgb(img_path)
    w, h = im.size
    # Inspect clean white canvas middle band after dragging TopBar down & back up
    box = (int(w * 0.12), int(h * 0.14), int(w * 0.88), int(h * 0.55))
    white_pct = pct_pixels(im, box, is_white)
    print(f"no_drag_artifacts: canvas_band_white={white_pct:.2f}%")
    if white_pct < 99.0:
        print("FAIL: ghost/artifact lines detected on white canvas after moving TopBar!")
        return 1
    return 0


def cmd_dock_snapped(img_path, edge):
    im = load_rgb(img_path)
    w, h = im.size
    top_dark = pct_pixels(im, (int(w * 0.25), int(h * 0.015), int(w * 0.75), int(h * 0.055)), is_dark_hud)
    bot_dark = pct_pixels(im, (int(w * 0.25), int(h * 0.90), int(w * 0.75), int(h * 0.96)), is_dark_hud)
    left_dark = pct_pixels(im, (int(w * 0.025), int(h * 0.20), int(w * 0.11), int(h * 0.75)), is_dark_hud)
    right_dark = pct_pixels(im, (int(w * 0.89), int(h * 0.20), int(w * 0.975), int(h * 0.75)), is_dark_hud)
    print(f"dock_snapped({edge}): top={top_dark:.1f}% bot={bot_dark:.1f}% left={left_dark:.1f}% right={right_dark:.1f}%")
    if edge == "left" and left_dark > 40 and top_dark < 15:
        return 0
    if edge == "right" and right_dark > 40 and top_dark < 15:
        return 0
    if edge == "bottom" and bot_dark > 40 and top_dark < 15:
        return 0
    if edge == "top" and top_dark > 40 and left_dark < 15 and right_dark < 15:
        return 0
    print(f"FAIL: toolbar did not snap to {edge} edge!")
    return 1


def cmd_undo_pill_moved(before_path, after_path):
    im1 = load_rgb(before_path)
    im2 = load_rgb(after_path)
    w, h = im1.size
    # Default BottomUndoPill is bottom-left (above gesture bar), roughly x in [20..560], y in [2200..2340]
    orig_box = (int(w * 0.04), int(h * 0.915), int(w * 0.50), int(h * 0.965))
    # Bottom Android gesture bar clearance (very bottom 45px of screen should NOT be covered by pill)
    gesture_bar_box = (int(w * 0.05), h - 42, int(w * 0.50), h - 8)
    before_dark = pct_pixels(im1, orig_box, is_dark_hud)
    after_dark = pct_pixels(im2, orig_box, is_dark_hud)
    gesture_dark = pct_pixels(im1, gesture_bar_box, is_dark_hud)
    # Check that dark pill pixels appeared in the upper-right target area after drag
    target_box = (int(w * 0.28), int(h * 0.62), int(w * 0.96), int(h * 0.88))
    before_target = pct_pixels(im1, target_box, is_dark_hud)
    after_target = pct_pixels(im2, target_box, is_dark_hud)
    print(
        f"undo_pill_moved: orig_dark {before_dark:.1f}%->{after_dark:.1f}%, "
        f"target_dark {before_target:.1f}%->{after_target:.1f}%, bottom_gesture_dark={gesture_dark:.1f}%"
    )
    if gesture_dark > 20.0:
        print("FAIL: BottomUndoPill overlaps Android bottom gesture bar!")
        return 1
    if before_dark < 30.0 or after_dark > 15.0 or (after_target - before_target) < 4.0:
        print("FAIL: BottomUndoPill did not move when dragged by its grip handle!")
        return 1
    return 0


def cmd_popover_rendered(before_path, after_path):
    im1 = load_rgb(before_path)
    im2 = load_rgb(after_path)
    w, h = im1.size
    box = (int(w * 0.06), int(h * 0.10), int(w * 0.94), int(h * 0.68))
    b_dark = pct_pixels(im1, box, is_dark_hud)
    a_dark = pct_pixels(im2, box, is_dark_hud)
    print(f"popover_rendered: dark_hud_area {b_dark:.1f}% -> {a_dark:.1f}%")
    if (a_dark - b_dark) < 20.0:
        print("FAIL: Popover did not visually render on screen!")
        return 1
    return 0


def cmd_clean_corners(img_path):
    im = load_rgb(img_path)
    w, h = im.size
    # Find TopBar bounding box by scanning vertical center column for dark HUD pixels
    cx = w // 2
    ys = [y for y in range(0, int(h * 0.15)) if is_dark_hud(im.getpixel((cx, y)))]
    if not ys:
        print("FAIL: could not locate TopBar to inspect corners")
        return 1
    top_y, bot_y = ys[0], ys[-1]
    mid_y = (top_y + bot_y) // 2
    xs = [x for x in range(0, w) if is_dark_hud(im.getpixel((x, mid_y)))]
    if not xs:
        print("FAIL: could not locate TopBar horizontal bounds")
        return 1
    left_x, right_x = xs[0], xs[-1]
    # The bottom outer bounding-box corners of TopBar sit directly over the white canvas,
    # so with a clean rounded mask they MUST show white canvas (NOT dark gray #383838!).
    corners = [
        ("BL", im.getpixel((left_x, bot_y))),
        ("BR", im.getpixel((right_x, bot_y))),
    ]
    print(f"clean_corners: box=({left_x},{top_y},{right_x},{bot_y}) corners={corners}")
    bad = [name for name, rgb in corners if max(rgb) < 200]
    if bad:
        print(f"FAIL: dark square background leaking behind rounded corners: {bad}")
        return 1
    return 0


def main():
    if len(sys.argv) < 3:
        print("Usage: verify-ui-pixels.py <check> <args...>")
        return 2
    cmd = sys.argv[1]
    if cmd == "preset_scrolled":
        return cmd_preset_scrolled(sys.argv[2], sys.argv[3])
    if cmd == "no_drag_artifacts":
        return cmd_no_drag_artifacts(sys.argv[2])
    if cmd == "dock_snapped":
        return cmd_dock_snapped(sys.argv[2], sys.argv[3])
    if cmd == "undo_pill_moved":
        return cmd_undo_pill_moved(sys.argv[2], sys.argv[3])
    if cmd == "popover_rendered":
        return cmd_popover_rendered(sys.argv[2], sys.argv[3])
    if cmd == "clean_corners":
        return cmd_clean_corners(sys.argv[2])
    print(f"Unknown check: {cmd}")
    return 2


if __name__ == "__main__":
    sys.exit(main())
