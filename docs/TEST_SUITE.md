# Krita Touch — Automated UI & Functional Test Suite

Run this suite on the Android emulator after every change before committing or releasing:

```bash
./scripts/run-ui-tests.sh
```

Options:
- `./scripts/run-ui-tests.sh --skip-install` — reuse the currently installed APK
- `./scripts/run-ui-tests.sh --suite tablet` — run only Suite A (Tablet Landscape)
- `./scripts/run-ui-tests.sh --suite phone` — run only Suite B (Phone Portrait)
- `./scripts/run-ui-tests.sh --suite landscape` — run only Suite C (Phone Landscape)

Every run captures timestamped screenshots and a `REPORT.md` under `test-results/<timestamp>/`, asserts that the app process stays alive, checks `adb logcat` for zero fatal/QML/TouchStudio errors, and verifies canvas drawing produces real pixel changes.

---

## Suite A — Tablet Landscape (`2560×1600 @ 320dpi`)

| ID | Feature / Regression | Steps | Expected Result |
| :--- | :--- | :--- | :--- |
| `T01` | Cold Launch, Splash & Zero Desktop Flash (#5, #6) | Force-stop, cold start, capture at +1s and +12s | Branded `#111116` splash on launch; lands straight on `Gallery` (`Krita Touch`) with zero desktop flash and zero startup popups |
| `T02` | Custom Canvas Modal (#4) | Tap `Custom...` -> tap `Create Canvas` | Clean dark modal opens; creates canvas with zero desktop chrome flash |
| `T03` | Finger Brush Drawing | Draw diagonal stroke on canvas | Crisp stroke rendered; screenshot byte/pixel diff vs blank canvas > 0 |
| `T04` | Size & Opacity Popdowns | Tap `40px` popdown -> close; tap `100%` popdown -> close | Both popdowns open cleanly below TopBar and dismiss cleanly |
| `T05` | Color Picker & Recent Dedup (#3) | Open Color Picker -> drag on Disc -> switch to `Palettes` tab | Only 1 distinct swatch added to `RECENT`; `Palettes` tab renders cleanly |
| `T06` | Undo, Redo & Undo History (#9) | Draw 2nd stroke -> tap History clock icon on bottom pill -> tap earlier step | `Undo History` popover lists all actions; tapping an earlier step jumps directly to that state |
| `T07` | Brush Library, Favorites & Stabilizer | Open Brushes -> switch to `Favorites` -> tap `Weighted` smoothing | Real Krita brush thumbnails load; unified `My Favorites` & smoothing modes work |
| `T08` | Smudge, Eraser, Fill & Eyedropper | Tap Smudge, Eraser, Fill (`ColorDrop Fill` bar), Eyedropper, back to Brush | Each tool activates cleanly; Fill shows bottom context bar |
| `T09` | Layers Stack & Actions | Open Layers -> `+Layer`, `+Grp`, expand `...`, toggle `Invert` | Nested layer tree updates live; canvas & thumbnails reflect changes |
| `T10` | Studio Tools Popover (#10) | Open `Tools` -> toggle `Mirror Horizontal` -> open `Transform` (6 modes) -> `Adjustments` -> `Animation Assist` | Tools popover always visible; Mirror axis draws live; 6-mode Transform bar, 14 Adjustments, and Animation Assist strip all render cleanly |
| `T11` | Movable Dock: Top / Left / Right (#8) | `Menu -> Prefs -> Left` -> open `Tools` -> `Right` -> `Top` | Toolbar switches cleanly to vertical Left/Right dock and back to Top; popovers anchor beside active dock edge without clipping |
| `T12` | Flatten Image & Desktop Round-Trip (#2) | `Menu -> Image -> Flatten Image` -> `Menu -> Desktop UI` -> `Menu -> Tablet UI` | Zero desktop chrome leak on Flatten; seamless Desktop ↔ Touch UI round-trip |

## Suite B — Phone Portrait (`1080×2410 @ 420dpi`)

Every critical regression is verified with real pixel assertions via `scripts/verify-ui-pixels.py` (no superficial full-frame `cmp` false positives):

| ID | Feature / Regression | Steps | Expected Result |
| :--- | :--- | :--- | :--- |
| `P01` | Phone Gallery & Smooth Preset Scroll (#13) | Clean cold boot on `1080×2410` -> swipe Quick Start Canvas row | `preset_scrolled`: asserts interior card pixels shifted revealing `A4 Print` + `Custom...` with zero stuck blue border |
| `P02` | Menu Over Gallery (#1) | Tap top-left Menu button on Gallery | `Krita Touch` menu renders cleanly over Gallery |
| `P03` | Rounded Corner Cleanliness (#17) | Tap `+ New` -> inspect outer corners of `TopBar` | `clean_corners`: asserts outer bounding corners show white canvas, zero dark square widget background |
| `P04` | Zero Drag Ghost Lines (#12) | Drag `TopBar` down and back up on blank canvas | `no_drag_artifacts`: asserts >=99% pristine white canvas with zero horizontal ghost lines |
| `P05a`–`P05d` | 4-Edge Toolbar Drag Snap (#14) | Drag `TopBar` grip to Right -> Left -> Bottom -> Top | `dock_snapped`: asserts toolbar docks cleanly to all 4 edges |
| `P06` | Undo Pill Drag & Gesture Clearance (#15) | Drag `BottomUndoPill` grip up-right | `undo_pill_moved`: asserts pill moves from origin to target and clears Android's bottom gesture bar |
| `P07` / `P07b` | Phone Tools Popover & Shared Host (#16) | Draw stroke -> tap `Tools` -> switch `Layers` & `Color` | `popover_rendered`: asserts `Tools` popover renders cleanly without freezing and shared `PopoverHost` switches reliably |

## Suite C — Phone Landscape (`2410×1080 @ 420dpi`)

| ID | Feature / Regression | Steps | Expected Result |
| :--- | :--- | :--- | :--- |
| `L01` | Side Dock on Landscape Phone (#8) | Resize to `2410×1080` -> `Menu -> Prefs -> Left` -> open `Tools` -> draw stroke -> reset to `Top` | Vertical Left dock maximizes vertical canvas space; Tools popover opens to the right of the dock cleanly |
