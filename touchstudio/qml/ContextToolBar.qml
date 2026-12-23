/*
 * SPDX-FileCopyrightText: 2026 Krita Mobile Touch Studio Contributors
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

import QtQuick 2.15
import QtQuick.Layouts 1.15

Item {
    id: root
    anchors.fill: parent

    readonly property color accent: "#3D8BFF"
    readonly property bool isMultiPointShape: touchStudio.activeTool === "shape"
        && (touchStudio.activeNativeToolId === "KisToolPath"
            || touchStudio.activeNativeToolId === "KisToolPolygon"
            || touchStudio.activeNativeToolId === "KisToolPolyline")

    component ToolChip: Rectangle {
        id: chip
        property string label: ""
        property bool primary: false
        property bool danger: false
        property bool active: false
        signal clicked()

        implicitWidth: Math.max(40, lbl.implicitWidth + 14)
        implicitHeight: 34
        radius: 9
        color: chipArea.pressed ? "#44FFFFFF"
               : (primary ? root.accent
                  : (danger ? "#33FF5252"
                     : (active ? "#333D8BFF" : "#1AFFFFFF")))
        border.width: (active || danger) ? 1 : 0
        border.color: danger ? "#88FF5252" : root.accent

        Text {
            id: lbl
            anchors.centerIn: parent
            text: chip.label
            color: danger ? "#FF9A9A" : "#FFFFFF"
            font.pixelSize: 11
            font.weight: (chip.primary || chip.active) ? Font.Bold : Font.Medium
        }

        MouseArea {
            id: chipArea
            anchors.fill: parent
            onClicked: chip.clicked()
        }
    }

    component BarDivider: Rectangle {
        implicitWidth: 1
        implicitHeight: 20
        color: "#28FFFFFF"
        Layout.leftMargin: 2
        Layout.rightMargin: 2
    }

    Rectangle {
        anchors.fill: parent
        radius: 14
        color: "#EC181820"
        border.width: 1
        border.color: "#33FFFFFF"
        clip: true

        Flickable {
            id: chipFlick
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            contentWidth: barRow.implicitWidth
            contentHeight: height
            flickableDirection: Flickable.HorizontalFlick
            boundsBehavior: Flickable.StopAtBounds
            pressDelay: 80
            clip: true
            onContentXChanged: touchStudio.requestUiRepaint()

            RowLayout {
                id: barRow
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                // ============================================================
                // SELECTION MODE (Procreate / Clip Studio Paint Power Bar)
                // ============================================================
                ToolChip { visible: touchStudio.activeTool === "selection"; active: touchStudio.activeSelectionToolId === "KisToolSelectOutline"; label: "Freehand"; onClicked: touchStudio.selectSelectionMode("KisToolSelectOutline") }
                ToolChip { visible: touchStudio.activeTool === "selection"; active: touchStudio.activeSelectionToolId === "KisToolSelectRectangular"; label: "Rect"; onClicked: touchStudio.selectSelectionMode("KisToolSelectRectangular") }
                ToolChip { visible: touchStudio.activeTool === "selection"; active: touchStudio.activeSelectionToolId === "KisToolSelectElliptical"; label: "Ellipse"; onClicked: touchStudio.selectSelectionMode("KisToolSelectElliptical") }
                ToolChip { visible: touchStudio.activeTool === "selection"; active: touchStudio.activeSelectionToolId === "KisToolSelectPolygonal"; label: "Poly"; onClicked: touchStudio.selectSelectionMode("KisToolSelectPolygonal") }
                ToolChip { visible: touchStudio.activeTool === "selection"; active: touchStudio.activeSelectionToolId === "KisToolSelectContiguous"; label: "Auto"; onClicked: touchStudio.selectSelectionMode("KisToolSelectContiguous") }
                ToolChip { visible: touchStudio.activeTool === "selection"; active: touchStudio.activeSelectionToolId === "KisToolSelectSimilar"; label: "Color"; onClicked: touchStudio.selectSelectionMode("KisToolSelectSimilar") }
                BarDivider { visible: touchStudio.activeTool === "selection" }
                ToolChip { visible: touchStudio.activeTool === "selection"; active: touchStudio.activeSelectionBooleanMode === "replace"; label: "Replace"; onClicked: touchStudio.setSelectionBooleanMode("replace") }
                ToolChip { visible: touchStudio.activeTool === "selection"; active: touchStudio.activeSelectionBooleanMode === "add"; label: "+Add"; onClicked: touchStudio.setSelectionBooleanMode("add") }
                ToolChip { visible: touchStudio.activeTool === "selection"; active: touchStudio.activeSelectionBooleanMode === "subtract"; label: "−Sub"; onClicked: touchStudio.setSelectionBooleanMode("subtract") }
                BarDivider { visible: touchStudio.activeTool === "selection" }
                ToolChip { visible: touchStudio.activeTool === "selection"; label: "Transform"; onClicked: touchStudio.selectTransformTool() }
                ToolChip { visible: touchStudio.activeTool === "selection"; label: "Fill"; onClicked: touchStudio.triggerAction("fill_selection_foreground_color_opacity") }
                ToolChip { visible: touchStudio.activeTool === "selection"; label: "Copy"; onClicked: touchStudio.triggerAction("edit_copy") }
                ToolChip { visible: touchStudio.activeTool === "selection"; label: "Cut"; onClicked: touchStudio.triggerAction("edit_cut") }
                ToolChip { visible: touchStudio.activeTool === "selection"; label: "Paste"; onClicked: touchStudio.triggerAction("edit_paste") }
                ToolChip { visible: touchStudio.activeTool === "selection"; label: "Feather"; onClicked: touchStudio.triggerAction("featherselection") }
                ToolChip { visible: touchStudio.activeTool === "selection"; label: "Invert"; onClicked: touchStudio.triggerAction("invert_selection") }
                ToolChip { visible: touchStudio.activeTool === "selection"; label: "Clear"; onClicked: touchStudio.triggerClearLayer() }
                ToolChip { visible: touchStudio.activeTool === "selection"; label: "Deselect"; onClicked: touchStudio.triggerAction("deselect") }
                ToolChip { visible: touchStudio.activeTool === "selection"; active: touchStudio.toolOptionsVisible; label: "Options"; onClicked: touchStudio.toggleToolOptions() }
                ToolChip { visible: touchStudio.activeTool === "selection"; label: "Done"; primary: true; onClicked: { touchStudio.toolOptionsVisible = false; touchStudio.selectBrush() } }

                // ============================================================
                // TRANSFORM MODE (Active Mode Highlight + Apply / Cancel!)
                // ============================================================
                ToolChip { visible: touchStudio.activeTool === "transform"; active: touchStudio.activeTransformMode === "KisToolTransformFree"; label: "Free"; onClicked: touchStudio.selectTransformMode("KisToolTransformFree") }
                ToolChip { visible: touchStudio.activeTool === "transform"; active: touchStudio.activeTransformMode === "KisToolTransformPerspective"; label: "Persp"; onClicked: touchStudio.selectTransformMode("KisToolTransformPerspective") }
                ToolChip { visible: touchStudio.activeTool === "transform"; active: touchStudio.activeTransformMode === "KisToolTransformWarp"; label: "Warp"; onClicked: touchStudio.selectTransformMode("KisToolTransformWarp") }
                ToolChip { visible: touchStudio.activeTool === "transform"; active: touchStudio.activeTransformMode === "KisToolTransformCage"; label: "Cage"; onClicked: touchStudio.selectTransformMode("KisToolTransformCage") }
                ToolChip { visible: touchStudio.activeTool === "transform"; active: touchStudio.activeTransformMode === "KisToolTransformLiquify"; label: "Liquify"; onClicked: touchStudio.selectTransformMode("KisToolTransformLiquify") }
                ToolChip { visible: touchStudio.activeTool === "transform"; active: touchStudio.activeTransformMode === "KisToolTransformMesh"; label: "Mesh"; onClicked: touchStudio.selectTransformMode("KisToolTransformMesh") }
                BarDivider { visible: touchStudio.activeTool === "transform" }
                ToolChip { visible: touchStudio.activeTool === "transform"; label: "Flip H"; onClicked: touchStudio.triggerAction("mirrorNodeX") }
                ToolChip { visible: touchStudio.activeTool === "transform"; label: "Flip V"; onClicked: touchStudio.triggerAction("mirrorNodeY") }
                ToolChip { visible: touchStudio.activeTool === "transform"; label: "90°"; onClicked: touchStudio.triggerAction("rotateLayerCW90") }
                ToolChip { visible: touchStudio.activeTool === "transform"; active: touchStudio.toolOptionsVisible; label: "Options"; onClicked: touchStudio.toggleToolOptions() }
                BarDivider { visible: touchStudio.activeTool === "transform" }
                ToolChip { visible: touchStudio.activeTool === "transform"; label: "Cancel"; danger: true; onClicked: { touchStudio.cancelCanvasTool(); touchStudio.toolOptionsVisible = false; touchStudio.selectBrush() } }
                ToolChip { visible: touchStudio.activeTool === "transform"; label: "Apply"; primary: true; onClicked: { touchStudio.commitCanvasTool(); touchStudio.toolOptionsVisible = false; touchStudio.selectBrush() } }

                // ============================================================
                // SHAPES MODE (1-Tap Switcher + Apply / Undo Pt / Cancel for Curve/Polygon/Polyline!)
                // ============================================================
                ToolChip { visible: touchStudio.activeTool === "shape"; active: touchStudio.activeNativeToolId === "KritaShape/KisToolLine"; label: "Line"; onClicked: touchStudio.selectNativeTool("KritaShape/KisToolLine", "shape") }
                ToolChip { visible: touchStudio.activeTool === "shape"; active: touchStudio.activeNativeToolId === "KritaShape/KisToolRectangle"; label: "Rect"; onClicked: touchStudio.selectNativeTool("KritaShape/KisToolRectangle", "shape") }
                ToolChip { visible: touchStudio.activeTool === "shape"; active: touchStudio.activeNativeToolId === "KritaShape/KisToolEllipse"; label: "Ellipse"; onClicked: touchStudio.selectNativeTool("KritaShape/KisToolEllipse", "shape") }
                ToolChip { visible: touchStudio.activeTool === "shape"; active: touchStudio.activeNativeToolId === "KisToolPath"; label: "Curve"; onClicked: touchStudio.selectNativeTool("KisToolPath", "shape") }
                ToolChip { visible: touchStudio.activeTool === "shape"; active: touchStudio.activeNativeToolId === "KisToolPolygon"; label: "Polygon"; onClicked: touchStudio.selectNativeTool("KisToolPolygon", "shape") }
                ToolChip { visible: touchStudio.activeTool === "shape"; active: touchStudio.activeNativeToolId === "KisToolPolyline"; label: "Polyline"; onClicked: touchStudio.selectNativeTool("KisToolPolyline", "shape") }
                BarDivider { visible: root.isMultiPointShape }
                ToolChip { visible: root.isMultiPointShape; label: "Undo Pt"; onClicked: touchStudio.undoCanvasPoint() }
                ToolChip { visible: root.isMultiPointShape; label: "Cancel"; danger: true; onClicked: touchStudio.cancelCanvasTool() }
                ToolChip { visible: root.isMultiPointShape; label: "Apply"; primary: true; onClicked: touchStudio.commitCanvasTool() }
                BarDivider { visible: touchStudio.activeTool === "shape" }
                ToolChip { visible: touchStudio.activeTool === "shape"; active: touchStudio.toolOptionsVisible; label: "Options"; onClicked: touchStudio.toggleToolOptions() }
                ToolChip { visible: touchStudio.activeTool === "shape"; label: "Done"; primary: !root.isMultiPointShape; onClicked: { if (root.isMultiPointShape) touchStudio.commitCanvasTool(); touchStudio.toolOptionsVisible = false; touchStudio.selectBrush() } }

                // ============================================================
                // GRADIENT MODE
                // ============================================================
                Text {
                    visible: touchStudio.activeTool === "gradient"
                    text: "Gradient"
                    color: "#D0D0DE"
                    font.pixelSize: 12
                    font.bold: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                }
                ToolChip { visible: touchStudio.activeTool === "gradient"; active: touchStudio.toolOptionsVisible; label: "Options"; onClicked: touchStudio.toggleToolOptions() }
                ToolChip { visible: touchStudio.activeTool === "gradient"; label: "Done"; primary: true; onClicked: { touchStudio.toolOptionsVisible = false; touchStudio.selectBrush() } }

                // ============================================================
                // ENCLOSE & FILL MODE
                // ============================================================
                Text {
                    visible: touchStudio.activeTool === "enclose_fill"
                    text: "Enclose & Fill"
                    color: "#D0D0DE"
                    font.pixelSize: 12
                    font.bold: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                }
                ToolChip { visible: touchStudio.activeTool === "enclose_fill"; active: touchStudio.toolOptionsVisible; label: "Options"; onClicked: touchStudio.toggleToolOptions() }
                ToolChip { visible: touchStudio.activeTool === "enclose_fill"; label: "Done"; primary: true; onClicked: { touchStudio.toolOptionsVisible = false; touchStudio.selectBrush() } }

                // ============================================================
                // SMART PATCH MODE
                // ============================================================
                Text {
                    visible: touchStudio.activeTool === "smart_patch"
                    text: "Smart Patch"
                    color: "#D0D0DE"
                    font.pixelSize: 12
                    font.bold: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                }
                ToolChip { visible: touchStudio.activeTool === "smart_patch"; active: touchStudio.toolOptionsVisible; label: "Options"; onClicked: touchStudio.toggleToolOptions() }
                ToolChip { visible: touchStudio.activeTool === "smart_patch"; label: "Done"; primary: true; onClicked: { touchStudio.toolOptionsVisible = false; touchStudio.selectBrush() } }

                // ============================================================
                // FILL / COLORDROP MODE
                // ============================================================
                Text {
                    visible: touchStudio.activeTool === "fill"
                    text: "ColorDrop Fill"
                    color: "#D0D0DE"
                    font.pixelSize: 12
                    font.bold: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                }
                ToolChip { visible: touchStudio.activeTool === "fill"; active: touchStudio.toolOptionsVisible; label: "Threshold & Options"; onClicked: touchStudio.toggleToolOptions() }
                ToolChip { visible: touchStudio.activeTool === "fill"; label: "Done"; primary: true; onClicked: { touchStudio.toolOptionsVisible = false; touchStudio.selectBrush() } }

                // ============================================================
                // CROP MODE (1-Tap Apply Crop & Cancel!)
                // ============================================================
                Text {
                    visible: touchStudio.activeTool === "crop"
                    text: "Crop"
                    color: "#D0D0DE"
                    font.pixelSize: 12
                    font.bold: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                }
                ToolChip { visible: touchStudio.activeTool === "crop"; active: touchStudio.toolOptionsVisible; label: "Ratio & Options"; onClicked: touchStudio.toggleToolOptions() }
                ToolChip { visible: touchStudio.activeTool === "crop"; label: "Cancel"; danger: true; onClicked: { touchStudio.cancelCanvasTool(); touchStudio.toolOptionsVisible = false; touchStudio.selectBrush() } }
                ToolChip { visible: touchStudio.activeTool === "crop"; label: "Apply Crop"; primary: true; onClicked: { touchStudio.commitCanvasTool(); touchStudio.toolOptionsVisible = false; touchStudio.selectBrush() } }

                // ============================================================
                // RADIAL SYMMETRY / MULTIBRUSH MODE
                // ============================================================
                Text {
                    visible: touchStudio.activeTool === "multibrush"
                    text: "Radial"
                    color: "#D0D0DE"
                    font.pixelSize: 12
                    font.bold: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                }
                ToolChip { visible: touchStudio.activeTool === "multibrush"; active: touchStudio.mirrorHorizontal; label: "Mirror H"; onClicked: touchStudio.toggleMirrorHorizontal() }
                ToolChip { visible: touchStudio.activeTool === "multibrush"; active: touchStudio.mirrorVertical; label: "Mirror V"; onClicked: touchStudio.toggleMirrorVertical() }
                ToolChip { visible: touchStudio.activeTool === "multibrush"; active: touchStudio.toolOptionsVisible; label: "Axes & Options"; onClicked: touchStudio.toggleToolOptions() }
                ToolChip { visible: touchStudio.activeTool === "multibrush"; label: "Done"; primary: true; onClicked: { touchStudio.toolOptionsVisible = false; touchStudio.selectBrush() } }

                // ============================================================
                // ASSISTANTS & GUIDES MODE (1-Tap Snap Toggle!)
                // ============================================================
                Text {
                    visible: touchStudio.activeTool === "assistant"
                    text: "Guides"
                    color: "#D0D0DE"
                    font.pixelSize: 12
                    font.bold: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                }
                ToolChip { visible: touchStudio.activeTool === "assistant"; active: touchStudio.snapToAssistants; label: touchStudio.snapToAssistants ? "Snap ON" : "Snap"; onClicked: touchStudio.toggleSnapToAssistants() }
                ToolChip { visible: touchStudio.activeTool === "assistant"; active: touchStudio.toolOptionsVisible; label: "Guide Options"; onClicked: touchStudio.toggleToolOptions() }
                ToolChip { visible: touchStudio.activeTool === "assistant"; label: "Done"; primary: true; onClicked: { touchStudio.toolOptionsVisible = false; touchStudio.selectBrush() } }

                // ============================================================
                // REFERENCE IMAGES MODE
                // ============================================================
                Text {
                    visible: touchStudio.activeTool === "reference"
                    text: "Reference"
                    color: "#D0D0DE"
                    font.pixelSize: 12
                    font.bold: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                }
                ToolChip { visible: touchStudio.activeTool === "reference"; label: "Paste Ref"; onClicked: touchStudio.triggerAction("paste_as_reference") }
                ToolChip { visible: touchStudio.activeTool === "reference"; active: touchStudio.toolOptionsVisible; label: "Load & Options"; onClicked: touchStudio.toggleToolOptions() }
                ToolChip { visible: touchStudio.activeTool === "reference"; label: "Done"; primary: true; onClicked: { touchStudio.toolOptionsVisible = false; touchStudio.selectBrush() } }

                // ============================================================
                // TEXT TOOL MODE
                // ============================================================
                Text {
                    visible: touchStudio.activeTool === "text"
                    text: "Text"
                    color: "#D0D0DE"
                    font.pixelSize: 12
                    font.bold: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                }
                ToolChip { visible: touchStudio.activeTool === "text"; active: touchStudio.toolOptionsVisible; label: "Font & Options"; onClicked: touchStudio.toggleToolOptions() }
                ToolChip { visible: touchStudio.activeTool === "text"; label: "Done"; primary: true; onClicked: { touchStudio.toolOptionsVisible = false; touchStudio.selectBrush() } }
            }
        }
    }
}
