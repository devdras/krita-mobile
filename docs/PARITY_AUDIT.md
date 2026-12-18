# Krita Mobile Touch Studio — Native Tooling & Procreate Feature Parity Audit

**Date:** 2026-12-18  
**Target Codebase:** Krita 6.0 (`src/krita/`) + Touch Studio Plugin (`src/krita/plugins/extensions/touchstudio/`)  
**Scope:** Exhaustive verification of all Touch Studio action/tool bindings against Krita 6.0 C++ sources, inventory of Krita native tooling exposure in Tablet Mode, and side-by-side feature & ergonomics parity matrix against Procreate.

---

## Executive Summary

| Metric | Result |
|---|---|
| **Tool IDs Audited** | 12 / 12 exist in Krita 6.0 (`KoToolFactoryBase`) — **4 have broken/incomplete Tablet Mode UX** (missing Tool Options controls + untracked in `slotActiveToolChanged`) |
| **Action IDs Audited** | 46 / 46 exist in Krita 6.0 — **1 is completely dead at runtime (`mirror_canvas`)** due to `KisActionManager` vs `KisKActionCollection` lookup bug |
| **Critical Semantic Bug** | **Clipping Mask** (`toggleLayerClippingMask`) toggles `disableAlphaChannel()` on a flat top-level layer (visually a no-op above an opaque background), and `LayersPopover` cannot display groups or masks |
| **Overall Procreate Parity Score** | **~58% Functional Parity / ~45% Ergonomic Parity** (core drawing, brushes, layers, color, animation bar, and gallery are solid; major gaps in Tool Options exposure, Brush Stabilizer/Editor, Transform sub-modes, Layer Groups/Masks, Adjustments/Filters, Time-lapse Recorder, and QuickShape/Gestures) |

---

## Part 1: Verification of Every Tool ID & Action ID in Touch Studio

### 1.1 Tool IDs (`KoToolManager::instance()->switchToolRequested`)

| Tool ID | Touch Studio Call Site | Krita 6.0 Registration | Runtime Status | Tablet Mode UX Notes |
|---|---|---|---|---|
| `KritaShape/KisToolBrush` | `TouchStudioController.cpp:504,525,537` | `plugins/tools/basictools/kis_tool_brush.h:144` | **OK** | Works. Smoothing/Stabilizer not exposed in HUD. |
| `KritaSelected/KisToolColorSampler` | `TouchStudioController.cpp:551` | `plugins/tools/basictools/kis_tool_colorsampler.h:123` | **OK** | Works. Sample mode (All vs Current layer) & radius hidden. |
| `KritaFill/KisToolFill` | `TouchStudioController.cpp:559` | `plugins/tools/basictools/kis_tool_fill.h:241` | **OK (Degraded)** | Works, but Threshold, Grow/Feather, Close Gaps, and Reference Mode are hidden in Tool Options. |
| `KisToolSelectOutline` | `TouchStudioController.cpp:567`, `ContextToolBar.qml:61` | `plugins/tools/selectiontools/kis_tool_select_outline.h:50` | **OK** | Works. Selection boolean mode (Add/Subtract/Intersect) hidden. |
| `KisToolSelectRectangular` | `ContextToolBar.qml:62` | `plugins/tools/selectiontools/kis_tool_select_rectangular.h:48` | **OK** | Works. |
| `KisToolSelectContiguous` | `ContextToolBar.qml:63` | `plugins/tools/selectiontools/kis_tool_select_contiguous.h:95` | **OK (Degraded)** | Works, but Fuzziness/Threshold & Grow/Feather are hidden in Tool Options. |
| `KisToolTransform` | `TouchStudioController.cpp:586` | `plugins/tools/tool_transform2/kis_tool_transform.h:369` | **OK (Degraded)** | Stuck in Freeform; Perspective/Warp/Cage/Liquify/Mesh sub-modes not exposed in `ContextToolBar`. |
| `KisToolCrop` | `TouchStudioController.cpp:594` | `plugins/tools/tool_crop/kis_tool_crop.h:214` | **OK** | Works. Aspect ratio lock / grow-canvas option hidden. |
| `ToolReferenceImages` | `TouchStudioController.cpp:602` | `plugins/tools/defaulttool/referenceimagestool/ToolReferenceImages.h` | **CRIPPLED** | No UI to add/load a reference image (only lives in hidden Tool Options). Not tracked in `slotActiveToolChanged()`. No `ContextToolBar`. |
| `SvgTextTool` | `TouchStudioController.cpp:610` | `plugins/tools/svgtexttool/SvgTextToolFactory.cpp:19` | **CRIPPLED** | Font/size/alignment/style require Text Properties / Tool Options docker (hidden). Not tracked in `slotActiveToolChanged()`. No `ContextToolBar`. |
| `KritaShape/KisToolMultiBrush` | `TouchStudioController.cpp:690` | `plugins/tools/basictools/kis_tool_multihand.h` | **CRIPPLED** | Cannot change symmetry type (Symmetry/Mirror/Translate/Snowflake) or brush axis count without hidden Tool Options. Not tracked in `slotActiveToolChanged()`. |
| `KisAssistantTool` | `TouchStudioController.cpp:698` | `plugins/assistants/Assistants/kis_assistant_tool.h:188` | **CRIPPLED** | Cannot pick assistant type (Perspective, Vanishing Point, Ellipse, Ruler, Parallel, Fisheye, Spline) or delete assistants without hidden Tool Options. Not tracked in `slotActiveToolChanged()`. |

### 1.2 Action IDs (`actionManager()->actionByName(...)`)

> **Root Cause Architecture Bug (`TouchStudioController.cpp:1417-1425`):**  
> `triggerKritaAction()` ONLY queries `m_viewManager->actionManager()->actionByName(actionName)`. In Krita 6.0, `KisActionManager::actionByName()` only searches `d->actions` (actions created via `createAction()` / `createStandardAction()`). Many native Krita actions—including **`mirror_canvas`**, **`show_brush_editor`**, **`recorder_record_toggle`**, **`recorder_export`**, and all **`KisToolTransform*`** sub-tool actions—are plain `QAction` / `KToggleAction` objects registered directly in `m_viewManager->actionCollection()`, NOT in `KisActionManager`. Falling back to `m_viewManager->actionCollection()->action(actionName)` fixes `mirror_canvas` immediately and unlocks all `KActionCollection`-only actions.

| Action ID | Touch Studio Call Site | Krita 6.0 Registration | Status |
|---|---|---|---|
| **`mirror_canvas`** | `TouchStudioController.cpp:626` (Wrench → Flip Canvas, Radial → Flip H) | `libs/ui/kis_mirror_manager.cpp:40` (`collection->addAction`) | **BROKEN / DEAD NO-OP** — Not in `KisActionManager`; `actionByName()` returns `nullptr`. |
| `view_show_canvas_only` | `TouchStudioOverlay.cpp:209` | `libs/ui/KisViewManager.cpp:777` (`createAction`) | **OK** |
| `edit_undo`, `edit_redo` | `TouchStudioController.cpp:621-622` | `libs/ui/KisMainWindow.cpp:3148,3151` (`createStandardAction`) | **OK** |
| `file_new`, `file_open`, `file_save`, `file_close` | `TouchStudioController.cpp:623,628,942,947` | `libs/ui/KisMainWindow.cpp:3134,3135,3142,3267` (`createStandardAction`) | **OK** |
| `file_export_file` | `TouchStudioController.cpp:624` | `libs/ui/KisMainWindow.cpp:3181` (`createAction`) | **OK** |
| `options_configure` | `WrenchPopover.qml:266` | `libs/ui/KisMainWindow.cpp:3275` (`createStandardAction`) | **OK** |
| `edit_cut`, `edit_copy`, `edit_paste` | `WrenchPopover.qml:201-204`, `RadialMenu.qml:68-69` | `libs/ui/kis_selection_manager.cc:98-100` (`createStandardAction`) | **OK** |
| `copy_merged`, `clear`, `invert_selection`, `deselect` | `TouchStudioController.cpp:625`, `WrenchPopover.qml:203`, `ContextToolBar.qml:64,66` | `libs/ui/kis_selection_manager.cc:123,129,132,138` (`createAction`) | **OK** |
| `reset_display`, `wrap_around_mode` | `TouchStudioController.cpp:627,662,683` | `libs/ui/KisViewManager.cpp:761,807` (`createAction`) | **OK** |
| `hmirror_action`, `vmirror_action` | `TouchStudioController.cpp:642,652,671,677` | `libs/ui/kis_paintop_box.cc:203,213` (`createAction`) | **OK** |
| `toggle_playback`, `previous_frame`, `next_frame` | `TouchStudioController.cpp:826,832,838,889` | `plugins/dockers/animation/KisAnimTimelineDocker.cpp:525,529,686` | **OK** *(depends on Timeline docker instantiated at startup)* |
| `add_blank_frame`, `add_duplicate_frame`, `remove_frames` | `TouchStudioController.cpp:844,853,862` | `plugins/dockers/animation/KisAnimTimelineFramesView.cpp:330,333,348` | **OK** *(depends on Timeline docker)* |
| `toggle_onion_skin` | `TouchStudioController.cpp:348,868` | `plugins/dockers/animation/KisOnionSkinsDocker.cpp:134` | **OK** *(depends on Onion Skins docker)* |
| `render_animation` | `TouchStudioController.cpp:883` | `libs/ui/KisMainWindow.cpp:3166` (`createAction`) | **OK** |
| `add_new_paint_layer`, `mirrorNodeX`, `mirrorNodeY` | `TouchStudioController.cpp:1094`, `ContextToolBar.qml:70-71` | `libs/ui/kis_node_manager.cpp:281,284,365` (`createAction`) | **OK** |
| `merge_layer`, `flatten_image` | `TouchStudioController.cpp:1181`, `WrenchPopover.qml:240` | `libs/ui/kis_layer_manager.cc:151,154` (`createAction`) | **OK** |
| `move_layer_up`, `move_layer_down` | `TouchStudioController.cpp:1195,1201` | `plugins/dockers/layerdocker/LayerBox.cpp:526,531` | **OK** *(depends on LayerBox docker)* |
| `import_layer_from_file` | `WrenchPopover.qml:234` | `libs/ui/kis_image_manager.cc:51` (`createAction`) | **OK** |
| `imagesize`, `canvassize` | `WrenchPopover.qml:238-239` | `libs/ui/imagesize/imagesize.cc:38,41` (`createAction`) | **OK** |
| `rotateLayerCW90` | `ContextToolBar.qml:72` | `plugins/extensions/rotateimage/rotateimage.cc:58` (`createAction`) | **OK** |
| `krita_filter_hsvadjustment`, `krita_filter_colorbalance`, `krita_filter_perchannel`, `krita_filter_levels`, `krita_filter_gaussian blur`, `krita_filter_sharpen` | `AdjustmentsPopover.qml:49-54` | `libs/ui/kis_filter_manager.cc:143` + respective filter plugins | **OK** *(all 6 filter IDs verified exact, including space in `"gaussian blur"`)* |

### 1.3 Non-Action Bugs Found During Code Inspection

1. **Clipping Mask Broken (`TouchStudioController.cpp:1151-1159`):** Calls `layer->disableAlphaChannel(!layer->alphaChannelDisabled())` on a top-level layer. In Krita, Inherit Alpha clips against the union of all sibling layers below it in the same group; on a top-level layer above an opaque white background, it has zero visible effect. Must use `create_quick_clipping_group` (or auto-wrap layer + base layer in a `KisGroupLayer`) AND render nested group/mask hierarchies in `LayersPopover`.
2. **Flat Layer Tree (`TouchStudioController.cpp:1056-1078`):** `refreshLayers()` only iterates `root->childCount()`. Any layers inside a `KisGroupLayer` and all `KisMask` children (Transparency, Filter, Transform, Selection, Colorize) are invisible and unselectable in Tablet Mode.
3. **Unused `SideBar.qml` (`TouchStudioOverlay.cpp:124`):** `m_sideBar` loads `BottomUndoPill.qml` instead of `SideBar.qml`. There is no persistent left-edge vertical Size/Opacity slider rail (unlike Procreate/Infinite Painter); artists must tap TopBar popdowns to adjust brush size or opacity.

---

## Part 2: Krita 6.0 Native Tooling Exposure Map

| Krita Native Tooling Area | Exposure Status in Tablet Mode | Details |
|---|---|---|
| **Freehand Brush / Smudge / Eraser / Presets / Tags / Favorites** | **Exposed (Native Touch UI)** | `TopBar`, `BrushPopover`, `BrushSizePopover`, `BrushOpacityPopover` |
| **Brush Editor (`show_brush_editor`)** | **Missing / Hidden** | Only in Desktop Mode (and registered in `actionCollection`, not `actionManager`). |
| **Brush Smoothing / Stabilizer (`set_*_brush_smoothing`)** | **Missing / Hidden** | Krita has 5 modes (None, Basic, Weighted, Stabilizer, Pixel-Perfect) — zero exposure in Tablet Mode. |
| **Geometric & Vector Drawing Tools** (Line, Rect, Ellipse, Polygon, Polyline, Bezier Path, Dynamic Brush, Calligraphy, Gradient, Enclose & Fill, Smart Patch, Colorize Mask / LazyBrush) | **Missing / Hidden** | None exposed in `ToolsPopover` or `TopBar`. |
| **Symmetry (H/V Mirror, Wrap-Around)** | **Exposed (Native Touch UI)** | `ToolsPopover` toggles `hmirror_action`, `vmirror_action`, `wrap_around_mode`. |
| **Radial Symmetry (`KisToolMultiBrush`) & Assistants (`KisAssistantTool`)** | **Exposed (Broken/Partial)** | Tool activates, but mode/axis/assistant-type picker is trapped in hidden Tool Options docker. |
| **Grid, Pixel Grid, Isometric Grid, Rulers, Guides, Snap-To** | **Missing / Hidden** | `view_grid`, `view_pixel_grid`, `GridDocker`, `view_ruler`, `view_snap_to_*` all hidden. |
| **Color Picker (Disc, Classic, Custom Palettes, Recent)** | **Exposed (Native Touch UI)** | `ColorPopover.qml` (standalone QML; does not sync with Krita `.kpl` `PaletteDocker`). |
| **Color Harmony / Gamut Mask / Wide Gamut / Digital Mixer / Value-Hex Input** | **Missing / Hidden** | Krita's `artisticcolorselector`, `gamutmask`, `digitalmixer`, `widegamutcolorselector` hidden; no Hex/RGB/HSB numeric input. |
| **Fill / ColorDrop (`KisToolFill`)** | **Exposed (Partial)** | Tool activates, but Threshold/Grow/Close Gaps/Reference options hidden. |
| **Layers (Paint Layer, Visibility, Opacity, 8 Blend Modes, Alpha Lock, Lock, Dup, Merge, Reorder, Delete)** | **Exposed (Native Touch UI)** | `LayersPopover.qml` (flat top-level only). |
| **Layer Groups, Masks (Transparency/Filter/Transform/Selection/Colorize), Vector/Fill/Clone/File Layers, Layer Styles, Rename, 60+ Blend Modes** | **Missing / Hidden** | Completely unreachable without switching to Desktop Mode. |
| **Selection (Freehand, Rect, Contiguous, Invert, Clear, Deselect)** | **Exposed (Native Touch UI)** | `ContextToolBar.qml`. Missing: Ellipse, Polygon, Magnetic, Color Range/Similar, Feather, Grow/Shrink, Select Opaque, Add/Subtract mode. |
| **Transform (Freeform + Flip H/V + Rotate 90°)** | **Exposed (Partial)** | `ContextToolBar.qml`. Missing: Perspective, Warp, Cage, Liquify, Mesh sub-modes (`KisToolTransform*`), Reset/Apply buttons. |
| **Adjustments & Filters (6 core filters)** | **Exposed (Desktop Dialog)** | `AdjustmentsPopover.qml` triggers Krita's Qt dialogs for HSL, Color Balance, Curves, Levels, Gaussian Blur, Sharpen. |
| **Remaining 40+ Filters, Filter Gallery (`filter_gallery`), G'MIC (`QMic`), Motion/Lens Blur, Gradient Map, Noise, Halftone, Unsharp, Invert** | **Missing / Hidden** | Only in Desktop Mode `Filter` menu. |
| **Canvas/Image Ops (Crop, Resize Image/Canvas, Flatten, Insert Image, Copy/Cut/Paste/Copy Merged, Save/Export)** | **Exposed (Desktop Dialog / Action)** | `WrenchPopover.qml`. **Flip Canvas (`mirror_canvas`) is broken.** Missing: Rotate Image, Canvas Info, Save As, Export PDF. |
| **Time-lapse Recorder (`recorder_record_toggle`, `recorder_export`)** | **Missing / Hidden** | Krita 6.0 has a full built-in Recorder docker with `actionCollection` actions — completely unexposed. |
| **Reference Images (`ToolReferenceImages`) & Text (`SvgTextTool`)** | **Exposed (Crippled)** | Tools activate, but adding images or editing font/size/alignment is trapped in hidden dockers. |
| **Animation Assist (Play, Prev/Next, 48-frame strip, +Frame, Dup, Del, Onion Skin, FPS, Export MP4)** | **Exposed (Native Touch UI)** | `AnimationBar.qml`. Missing: >48 frames, Onion Skin tint/depth settings, Audio, Playback loop range, Hold frames. |
| **Touch Gestures & Radial Menu** | **Exposed (Partial)** | Krita native 2/3/4-finger gestures work on canvas; `RadialMenu.qml` has 6 hardcoded slots (non-customizable, Flip H broken). |

---

## Part 3: Procreate vs. Krita Touch Studio vs. Krita Native — Parity Matrix

### 3.1 Drawing & Brush Tools

| Feature | Procreate (Access & UX) | Krita Touch Studio (Current Access & UX) | Krita Native Capability | Parity |
|---|---|---|---|---|
| **Brush / Smudge / Eraser** | Top-right 3 icons (1 tap). Tap active icon to open Brush Library. Separate last-used preset per tool. | Top-right icons (1 tap). Tap active icon opens `BrushPopover`. Tracks `m_lastBrushPreset`, `m_lastSmudgePreset`, `m_lastEraserPreset`. | Full (`KisToolBrush` + `eraserMode` + smudge engine). | **High** |
| **Size & Opacity Adjustment** | Persistent left-edge vertical sliders (0 taps — instant drag while drawing) + snap-to-memory ticks. | TopBar `Size` / `Opacity` buttons → opens popover → drag horizontal slider (2 interactions; `SideBar.qml` unused). | Full (`KoCanvasResource::Size/Opacity/Flow`). | **Medium** (UX friction) |
| **Brush Stabilizer / StreamLine** | Per-brush StreamLine & Stabilization in Brush Studio + global Pressure/Smoothing curve. | **Missing.** Not exposed anywhere in Tablet Mode. | Full (`set_no/simple/weighted/stabilizer/pixel_perfect_brush_smoothing` + distance/delay). | **Gap** |
| **QuickShape (Hold to snap Line/Arc/Ellipse/Rect/Poly)** | Draw & hold pen at end of stroke → snaps to geometric shape + "Edit Shape" handles. | **Missing.** Neither QuickShape nor Krita's Line/Rect/Ellipse/Bezier tools are exposed. | Partial: No hold-to-snap QuickShape, but has dedicated `KisToolLine`, `KisToolRectangle`, `KisToolEllipse`, `KisToolPath`, `KisToolPolyline`, `KisToolPolygon`, `KarbonCalligraphyTool`. | **Gap** |
| **Brush Studio / Editor** | Tap any brush in Library → full touch-friendly Brush Studio (Tip, Dynamics, Grain, Taper, Pressure). | **Missing.** Only Flow slider in `BrushPopover` footer. | Full (`show_brush_editor` in `actionCollection`, desktop Qt dialog). | **Gap** |
| **Brush Favorites & Search** | Pinned "Recent" + custom Sets; drag to reorder. | `Favorites` star toggle + tag filter + live search box in `BrushPopover`. | Full (`KisTagModel` + `KisTagFilterResourceProxyModel`). | **High** |

### 3.2 Symmetry, Guides & Assistants

| Feature | Procreate (Access & UX) | Krita Touch Studio (Current Access & UX) | Krita Native Capability | Parity |
|---|---|---|---|---|
| **Horizontal / Vertical / Quadrant Symmetry** | Wrench → Canvas → Drawing Guide → Edit Drawing Guide → Symmetry (H/V/Quadrant). | Tools → Mirror Horizontal / Mirror Vertical (2 taps; can enable both for Quadrant). **Faster than Procreate!** | Full (`hmirror_action`, `vmirror_action` + draggable canvas axis handles). | **High** |
| **Radial / Rotational Symmetry** | Drawing Guide → Symmetry → Radial / Rotational. | Tools → Radial Symmetry (`KisToolMultiBrush`). **Crippled:** stuck at default axes count; cannot switch Symmetry/Snowflake/Translate modes. | Full (`KisToolMultiBrush` with configurable axes, Mirror, Translate, Snowflake). | **Low** (crippled) |
| **2D Grid / Isometric / Perspective Guides** | Wrench → Canvas → Drawing Guide (2D Grid, Isometric, 1/2/3-point Perspective) + Assisted Drawing toggle per layer. | Tools → Assistants & Guides (`KisAssistantTool`). **Crippled:** cannot choose assistant type or toggle `view_grid` / `view_pixel_grid` / snap-to-assistant. | Full (`KisAssistantTool` with 10 assistant types + `view_grid` + `GridDocker` isometric/rect grid). | **Low** (crippled) |
| **Wrap-Around Seamless Pattern Mode** | Not native in Procreate. | Tools → Wrap-Around Pattern Mode (2 taps). | Full (`wrap_around_mode` + H/V/Both direction). | **Exceeds Procreate** |
| **Reference Companion Window** | Wrench → Canvas → Reference (floating draggable window: Canvas / Image / Face). | Tools/Menu → Reference Images (`ToolReferenceImages`). **Crippled:** no button to load an image; no floating preview window. | Partial (`ToolReferenceImages` pins images on canvas + `Overview` docker for canvas preview). | **Low** (crippled) |

### 3.3 Color & Fill

| Feature | Procreate (Access & UX) | Krita Touch Studio (Current Access & UX) | Krita Native Capability | Parity |
|---|---|---|---|---|
| **Color Disc & Classic Picker** | Top-right Color dot → Disc / Classic tabs + History strip. | Top-right Color dot → Disc / Classic tabs + Recent strip. | Full (QML custom widget synced to `fgColor`). | **High** |
| **Color Harmony** | Color popover → Harmony tab (Complementary, Split, Analogous, Triadic, Tetradic). | **Missing.** | Partial (`ArtisticColorSelector` + `GamutMask` dockers). | **Gap** |
| **Value / Hex / RGB / HSB Sliders** | Color popover → Value tab (HSB/RGB sliders + editable Hex field). | Hex code is **read-only** text in header; no numeric/slider input. | Full (`SpecificColorSelector` docker). | **Gap** |
| **Custom Palettes** | Color popover → Palettes tab (create, rename, import `.swatches`, set default, extract from photo). | Color popover → Palettes tab (create, delete, add/remove swatches, persisted in config JSON). Does not sync with Krita `.kpl` palettes; no rename. | Full (`PaletteDocker` with `.kpl` / `.gpl` / `.aco` import/export). | **Medium** |
| **Eyedropper** | Touch & hold canvas (or sidebar square + drag) with live color loupe (old vs new). | TopBar Eyedropper button → tap canvas (2 taps; switches tool away from brush). No press-and-hold loupe wired. | Full (`KisToolColorSampler` + touch-hold configurable in Input Manager). | **Medium** |
| **ColorDrop / Fill + Threshold / Close Gaps** | Drag Color dot onto canvas; hold & slide left/right for ColorDrop Threshold; Recolor / Continue Filling. | TopBar Fill button → tap region (2 taps). **No Threshold, Grow, Feather, Close Gaps, or Sample All Layers** controls exposed. | Full (`KisToolFill` has Threshold, Spread, Grow, Feather, Close Gaps, Reference: Current/All/Labels + `KisToolEncloseAndFill`). | **Low** |

### 3.4 Layers & Masks

| Feature | Procreate (Access & UX) | Krita Touch Studio (Current Access & UX) | Krita Native Capability | Parity |
|---|---|---|---|---|
| **Add / Dup / Delete / Merge / Reorder** | Layers icon → `+`, swipe left (Lock/Dup/Del), pinch layers to merge, drag to reorder. | `LayersPopover` → `+`, top action bar (`Dup`, `Merge`, `Up`, `Down`, `Del`). No drag-to-reorder or swipe actions. | Full (`KisNodeManager` / `KisLayerManager`). | **Medium** |
| **Visibility & Opacity** | Checkbox + tap `N` for Blend/Opacity slider (or 2-finger tap layer). | Eye icon + expand (`...`) → Opacity slider. | Full. | **High** |
| **Blend Modes** | 26 blend modes grouped by Darken/Lighten/Contrast/Difference/Color. | Only **8 blend modes** in horizontal strip (`Normal`, `Multiply`, `Screen`, `Overlay`, `Soft Light`, `Add`, `Darken`, `Lighten`). | 70+ blend modes (`KoCompositeOpRegistry`). | **Low** |
| **Alpha Lock** | 2-finger swipe right on layer (or Layer menu → Alpha Lock). | Expand layer → `Alpha Lock` button. | Full (`KisPaintLayer::setAlphaLocked`). | **High** |
| **Clipping Mask** | Tap layer → Clipping Mask (clips to layer directly below). | Expand layer → `Clipping` button. **BROKEN:** calls `disableAlphaChannel()` on top-level layer (no-op over opaque background). | Full via `create_quick_clipping_group` (wraps in `KisGroupLayer` + Inherit Alpha). | **Broken** |
| **Layer Groups** | Drag layer onto layer (or multi-select → Group); collapsible hierarchy. | **Missing.** `refreshLayers()` is flat 1-level; cannot create, expand, or access group children. | Full (`add_new_group_layer`, `create_quick_group`, `quick_ungroup`). | **Gap** |
| **Layer Masks (Transparency / Filter / Transform / Colorize)** | Tap layer → Mask (grayscale alpha mask). | **Missing.** Cannot create, view, or select any masks. | Exceeds Procreate (`add_new_transparency_mask`, `add_new_filter_mask`, `add_new_transform_mask`, `add_new_colorize_mask`). | **Gap** |
| **Layer Utilities (Rename, Clear, Invert, Fill, Select Opaque, Reference Layer, Layer Styles)** | Tap layer → Rename, Select, Copy, Fill Layer, Clear, Alpha Lock, Mask, Clipping Mask, Invert, Reference. | Only Clear Active Layer (in Menu/Radial). Missing Rename, Invert, Fill Layer, Select Opaque (`selectopaque`), Color Labels, Layer Styles (`layer_style`). | Full (all native actions exist). | **Low** |

### 3.5 Selection & Transform

| Feature | Procreate (Access & UX) | Krita Touch Studio (Current Access & UX) | Krita Native Capability | Parity |
|---|---|---|---|---|
| **Selection Modes** | Top-left Ribbon → Automatic, Freehand, Rectangle, Ellipse + Add/Remove, Invert, Feather, Save & Load, Copy & Paste, Color Fill, Clear. | Tools → Selection → `ContextToolBar` has Freehand, Rect, Auto (Contiguous), Invert, Clear, Deselect, Done. Missing: Ellipse, Polygon, Magnetic, Similar/Color Range, Add/Subtract toggle, Feather (`featherselection`), Grow/Shrink (`growselection`/`shrinkselection`). | Full (7 selection tools + Feather, Grow, Shrink, Border, Smooth, Color Range, Select Opaque). | **Medium** |
| **Transform Modes** | Top-left Arrow → Freeform, Uniform, Distort, Warp (Advanced Mesh) + Flip H/V, Rotate 45°, Fit to Canvas, Snapping, Interpolation. | Tools → Transform → `ContextToolBar` has Flip H, Flip V, Rotate 90°, Done. **Missing:** Perspective, Warp, Cage, Liquify, Mesh sub-mode chips, Reset, Apply. | Full (`KisToolTransformFree`, `Perspective`, `Warp`, `Cage`, `Liquify`, `Mesh` actions exist in `actionCollection`). | **Low** |
| **Liquify** | Adjustments → Liquify (Push, Twirl, Pinch, Expand, Crystals, Edge, Reconstruct). | **Missing.** | Full (`KisToolTransformLiquify` — Push, Grow, Shrink, Swirl, Offset). | **Gap** |

### 3.6 Adjustments & Filters

| Feature | Procreate (Access & UX) | Krita Touch Studio (Current Access & UX) | Krita Native Capability | Parity |
|---|---|---|---|---|
| **Color Adjustments (HSB/HSL, Color Balance, Curves, Levels)** | Top-left Wand → 1-tap touch sliders with live preview (Layer or Pencil mode). | Tools → Adjustments → opens Krita desktop Qt dialog for HSL, Color Balance, Curves, Levels. | Full (plus Auto Contrast, Desaturate, Invert, Dodge/Burn, Posterize, Threshold). | **Medium** (desktop dialogs) |
| **Blur & Sharpen (Gaussian, Motion, Perspective/Lens, Sharpen/Unsharp)** | Wand → Gaussian Blur, Motion Blur, Perspective Blur, Sharpen (slide finger across canvas for % intensity). | Adjustments → Gaussian Blur, Sharpen (desktop dialogs). Missing: Motion Blur (`krita_filter_motion blur`), Lens Blur (`krita_filter_lens blur`), Unsharp Mask (`krita_filter_unsharp`). | Full. | **Medium** |
| **Creative / Stylize (Gradient Map, Noise, Halftone, Chromatic Aberration, Bloom, Glitch)** | Wand → Gradient Map, Noise, Halftone, Bloom, Glitch, Chromatic Aberration. | **Missing.** | Partial/Full: `krita_filter_gradientmap`, `krita_filter_noise`, `krita_filter_halftone`, `krita_filter_oilpaint`, `krita_filter_pixelize`, `krita_filter_wave`, `filter_gallery`, and **G'MIC (`QMic`)** (500+ filters). | **Gap** |

### 3.7 Canvas, File & Sharing

| Feature | Procreate (Access & UX) | Krita Touch Studio (Current Access & UX) | Krita Native Capability | Parity |
|---|---|---|---|---|
| **Gallery & Quick Canvas Creation** | Full-screen Gallery grid, Stacks, `+` quick canvas presets, Swipe to Share/Dup/Delete. | `GalleryHome.qml` with 5 quick canvas presets + Recent Artworks grid with thumbnails + `Open...`. Missing: Duplicate/Delete/Rename/Stacks in Gallery. | Partial (recent files list + `file_new`/`file_open`). | **Medium-High** |
| **Crop & Resize / Canvas Info** | Wrench → Canvas → Crop & Resize (interactive + DPI/dimensions) & Canvas Information. | Menu → Image → Crop Tool, Resize Image, Resize Canvas. Missing: Canvas Info (`image_properties`), Rotate Canvas 90°/180° (`rotateImageCW90`). | Full. | **Medium** |
| **Flip Canvas (View Mirror)** | Wrench → Canvas → Flip Horizontally/Vertically (or QuickMenu). | Menu → View → Flip Canvas Horizontally / Radial → Flip H. **BROKEN (`mirror_canvas` is dead!).** | Full (`mirror_canvas` in `actionCollection`). | **Broken** |
| **Time-Lapse Recording & Export** | Automatic background recording; Wrench → Video → Replay & Export (30s / Full / 4K). | **Missing.** | Full (`Recorder` docker: `recorder_record_toggle`, `recorder_export` in `actionCollection`). | **Gap** |
| **Save / Export (KRA, PSD, PNG, JPEG, PDF)** | Wrench → Share → Procreate, PSD, PDF, JPEG, PNG, TIFF, GIF, MP4. | Menu → File → Save (`.kra`), Export (`.png/.psd/.jpg`), Render Animation (`.mp4`). Missing: Save As (`file_save_as`), Export PDF (`file_export_pdf`). | Full. | **High** |
| **Insert Photo / Copy / Paste** | Wrench → Add → Insert a file / Insert a photo / Cut / Copy / Copy Canvas / Paste. | Menu → Edit (Cut/Copy/Copy Merged/Paste) & Menu → Image → Insert Image as Layer (`import_layer_from_file`). | Full. | **High** |
| **Preferences & Gesture Controls** | Wrench → Prefs (Left-hand, Cursor, Pressure Curve) + Gesture Controls panel. | Menu → Prefs (Finger Painting toggle, Sidebar Left/Right, Reset Toolbar Positions, Krita Full Settings). | Full (`options_configure`). | **Medium-High** |

### 3.8 Text & Vector

| Feature | Procreate (Access & UX) | Krita Touch Studio (Current Access & UX) | Krita Native Capability | Parity |
|---|---|---|---|---|
| **Add & Style Text** | Wrench → Add → Add Text → on-canvas editing + Font/Style/Kerning/Leading popover. | Menu → Image → Add Text (`SvgTextTool`). **Crippled:** no Font/Size/Alignment UI when dockers are hidden. | Full (Krita 6.0 `SvgTextTool` + `TextProperties` docker). | **Low** |
| **Vector Layers & Shapes** | No vector layers (raster only). | **Missing.** | Exceeds Procreate (`add_new_shape_layer`, `InteractionTool`, `PathTool`, SVG shapes). | **Gap** |

### 3.9 Animation Assist

| Feature | Procreate (Access & UX) | Krita Touch Studio (Current Access & UX) | Krita Native Capability | Parity |
|---|---|---|---|---|
| **Timeline Bar & Frame Scrubber** | Bottom bar: Play/Pause, scrollable frame thumbnails, Add Frame, Onion Skin, Settings (FPS, Loop/Ping-Pong/One-Shot, Onion opacity/count/color), Background/Foreground frames. | `AnimationBar.qml`: Play/Pause, Prev/Next, 48-frame numbered strip with keyframe dots, `+ Frame`, `Dup`, `Del`, `Onion`, FPS (`-/+` by 2), `Export`. **Limits:** hardcoded 48 frames max; no frame thumbnails; no Onion Skin settings; no Background/Foreground pin. | Full (`KisAnimTimelineDocker`, `KisOnionSkinsDocker`, unlimited frames, multi-layer timeline, audio). | **Medium** |

### 3.10 Gestures & QuickMenu

| Feature | Procreate (Access & UX) | Krita Touch Studio (Current Access & UX) | Krita Native Capability | Parity |
|---|---|---|---|---|
| **Multi-Finger Canvas Gestures** | 2-finger tap Undo, 3-finger tap Redo, Pinch/Rotate/Pan, 3-finger swipe down Copy/Paste menu, 3-finger scrub Clear, 4-finger tap Fullscreen. | Krita native (`kritadefault.profile`): 2-finger tap Undo, 3-finger tap Redo, 4-finger tap Canvas-Only, Pinch/Rotate/Pan. Missing: 3-finger swipe Copy/Paste, 3-finger scrub Clear, tap-outside-HUD gesture sync with `hudVisible`. | Full in `KisTouchGestureAction` + `KisInputManager` (customizable profiles). | **Medium-High** |
| **QuickMenu / Radial Menu** | Configurable gesture (e.g. Touch & Hold / Sidebar square) → 6 customizable radial slots. | Bottom-left pill button → `RadialMenu.qml` (6 hardcoded slots: Clear, Flip H [broken], Copy, Paste, Reset View, Hide HUD). Not customizable; no gesture trigger. | Krita also has native Right-Click / Stylus-Button Pop-up Palette (`KisPopupPalette`). | **Medium** |
| **Stylus / Palm Rejection** | Apple Pencil hover, double-tap switch tool, Palm Support. | Finger Painting toggle (`disableTouchOnCanvas`), Android edge-exclusion rect for sidebar pill. | Full Qt tablet/S Pen pressure, tilt, rotation, barrel button support. | **High** |

---

## Part 4: Prioritized Roadmap — "Top Gaps to Close Next"

### P0 — Fix Broken / Dead / Crippled Wiring (Immediate)

1. **Fix `triggerKritaAction()` fallback to `actionCollection()` (`TouchStudioController.cpp:1417`)**
   - Immediately revives **Flip Canvas Horizontally** & **Radial Flip H** (`mirror_canvas`).
   - Unlocks `show_brush_editor`, `recorder_record_toggle`, `recorder_export`, and all 6 `KisToolTransform*` actions.
2. **Fix Clipping Mask & Nested Layer/Mask Tree (`TouchStudioController.cpp:1056,1151` + `LayersPopover.qml`)**
   - Wire Clipping Mask to Krita's `create_quick_clipping_group` (or auto-wrap in `KisGroupLayer`) so clipping actually clips to the base layer.
   - Make `refreshLayers()` walk `KisGroupLayer` children and `KisMask` nodes with indentation/collapse state so groups & masks are visible and editable in Tablet Mode.
3. **Track All Active Tools & Extend `ContextToolBar.qml`**
   - Update `slotActiveToolChanged()` to recognize `KritaShape/KisToolMultiBrush`, `KisAssistantTool`, `ToolReferenceImages`, and `SvgTextTool`.
   - Add `ContextToolBar` strips with a **Done** button and essential quick controls for each of those tools (plus a **"Paste as Reference"** / **"Add Reference"** action for `ToolReferenceImages`!).

### P1 — High-Value Missing Native Krita Tooling (Biggest Procreate Parity Wins)

4. **Transform Sub-Mode Bar (`ContextToolBar.qml`)**
   - Expose all 6 native Krita transform modes directly in the Transform context bar: **Freeform** (`KisToolTransformFree`), **Perspective** (`KisToolTransformPerspective`), **Warp** (`KisToolTransformWarp`), **Cage** (`KisToolTransformCage`), **Liquify** (`KisToolTransformLiquify`), and **Mesh** (`KisToolTransformMesh`) — instantly closing both Transform and Liquify parity gaps!
5. **Brush Stabilizer & Brush Editor Access**
   - Add a **Smoothing / Stabilizer** segmented selector (`None | Basic | Weighted | Stabilizer`) in `BrushPopover` or `TopBar` using `set_*_brush_smoothing` actions.
   - Add an **"Edit Brush..."** button in `BrushPopover` header calling `show_brush_editor`.
6. **Tool Options Quick-Drawer (or Targeted Controls for Fill, Multibrush, Assistants, Text)**
   - Either expose a floating toggleable **Tool Options** sheet (`KoToolDocker`) for complex tools, OR add dedicated QML controls in `ContextToolBar` for:
     - **Fill**: Threshold, Grow, Close Gaps, Reference (Current/All).
     - **Selection**: Add Ellipse (`KisToolSelectElliptical`), Feather (`featherselection`), Grow/Shrink, Select Opaque (`selectopaque`).
     - **Guides**: Toggle Grid (`view_grid`), Pixel Grid (`view_pixel_grid`), Snap to Grid/Assistants (`view_snap_to_grid`, `view_toggle_painting_assistants`).
7. **Expand `LayersPopover` Blend Modes & Layer Actions**
   - Expand blend modes from 8 → 20+ (add `color_dodge`, `color_burn`, `linear_burn`, `linear_dodge`, `hard_light`, `difference`, `exclusion`, `hue`, `saturation`, `color`, `luminosity`, `erase`).
   - Add **New Group** (`add_new_group_layer`), **Add Mask** (`add_new_transparency_mask`), **Clear**, **Invert** (`krita_filter_invert`), **Rename**, and **Select Opaque** (`selectopaque`).
8. **Expand `AdjustmentsPopover` + Time-Lapse Recorder**
   - Add **Motion Blur** (`krita_filter_motion blur`), **Lens Blur** (`krita_filter_lens blur`), **Unsharp Mask** (`krita_filter_unsharp`), **Gradient Map** (`krita_filter_gradientmap`), **Noise** (`krita_filter_noise`), **Halftone** (`krita_filter_halftone`), **Invert** (`krita_filter_invert`), **Filter Gallery** (`filter_gallery`), and **G'MIC** (`QMic` if available).
   - Add **Record Time-Lapse** (`recorder_record_toggle`) & **Export Time-Lapse** (`recorder_export`) to `WrenchPopover` → View/File.

### P2 — Procreate Ergonomics & Polish

9. **Persistent Edge Size/Opacity Slider Rail (Optional Toggle)**
   - Re-enable/refine `SideBar.qml` (or a compact collapsible left-edge dual slider rail) so artists can scrub Brush Size & Opacity in 1 gesture without opening popovers.
10. **Color Picker Value/Hex Input & Harmony Tab**
    - Make the Hex field editable and add HSB/RGB numeric sliders + a basic Color Harmony tab (Complementary, Analogous, Triadic) in `ColorPopover.qml`.
11. **Dynamic Animation Timeline**
    - Replace hardcoded `model: 48` in `AnimationBar.qml` with dynamic end-frame expansion (e.g. `max(48, highestKeyframe + 12)`), plus a playback range/loop toggle.
12. **Geometric Shape Tools & Customizable Radial QuickMenu**
    - Add a **Shapes** section in `ToolsPopover` (`KisToolLine`, `KisToolRectangle`, `KisToolEllipse`, `KisToolPath`, `KritaFill/KisToolGradient`, `KisToolEncloseAndFill`).
    - Allow users to customize the 6 slots of `RadialMenu.qml` and trigger it via touch gesture.
