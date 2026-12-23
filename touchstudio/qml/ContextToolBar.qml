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

    component ToolChip: Rectangle {
        id: chip
        property string label: ""
        property bool primary: false
        property bool active: false
        signal clicked()

        implicitWidth: Math.max(40, lbl.implicitWidth + 12)
        implicitHeight: 34
        radius: 9
        color: chipArea.pressed ? "#44FFFFFF" : (primary ? root.accent : (active ? "#333D8BFF" : "#1AFFFFFF"))
        border.width: active ? 1 : 0
        border.color: root.accent

        Text {
            id: lbl
            anchors.centerIn: parent
            text: chip.label
            color: "#FFFFFF"
            font.pixelSize: 11
            font.weight: chip.primary ? Font.Bold : Font.Medium
        }

        MouseArea {
            id: chipArea
            anchors.fill: parent
            onClicked: chip.clicked()
        }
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

                // SELECTION MODE
                ToolChip { visible: touchStudio.activeTool === "selection"; active: touchStudio.activeSelectionToolId === "KisToolSelectOutline"; label: "Freehand"; onClicked: touchStudio.selectSelectionMode("KisToolSelectOutline") }
                ToolChip { visible: touchStudio.activeTool === "selection"; active: touchStudio.activeSelectionToolId === "KisToolSelectRectangular"; label: "Rect"; onClicked: touchStudio.selectSelectionMode("KisToolSelectRectangular") }
                ToolChip { visible: touchStudio.activeTool === "selection"; active: touchStudio.activeSelectionToolId === "KisToolSelectElliptical"; label: "Ellipse"; onClicked: touchStudio.selectSelectionMode("KisToolSelectElliptical") }
                ToolChip { visible: touchStudio.activeTool === "selection"; active: touchStudio.activeSelectionToolId === "KisToolSelectContiguous"; label: "Auto"; onClicked: touchStudio.selectSelectionMode("KisToolSelectContiguous") }
                ToolChip { visible: touchStudio.activeTool === "selection"; label: "Feather"; onClicked: touchStudio.triggerAction("featherselection") }
                ToolChip { visible: touchStudio.activeTool === "selection"; label: "Invert"; onClicked: touchStudio.triggerAction("invert_selection") }
                ToolChip { visible: touchStudio.activeTool === "selection"; label: "Clear"; onClicked: touchStudio.triggerClearLayer() }
                ToolChip { visible: touchStudio.activeTool === "selection"; label: "Deselect"; onClicked: touchStudio.triggerAction("deselect") }
                ToolChip { visible: touchStudio.activeTool === "selection"; active: touchStudio.toolOptionsVisible; label: "Options"; onClicked: touchStudio.toggleToolOptions() }
                ToolChip { visible: touchStudio.activeTool === "selection"; label: "Done"; primary: true; onClicked: { touchStudio.toolOptionsVisible = false; touchStudio.selectBrush() } }

                // TRANSFORM MODE (All 6 native Krita modes including Liquify & Warp!)
                ToolChip { visible: touchStudio.activeTool === "transform"; label: "Free"; onClicked: touchStudio.selectTransformMode("KisToolTransformFree") }
                ToolChip { visible: touchStudio.activeTool === "transform"; label: "Persp"; onClicked: touchStudio.selectTransformMode("KisToolTransformPerspective") }
                ToolChip { visible: touchStudio.activeTool === "transform"; label: "Warp"; onClicked: touchStudio.selectTransformMode("KisToolTransformWarp") }
                ToolChip { visible: touchStudio.activeTool === "transform"; label: "Cage"; onClicked: touchStudio.selectTransformMode("KisToolTransformCage") }
                ToolChip { visible: touchStudio.activeTool === "transform"; label: "Liquify"; onClicked: touchStudio.selectTransformMode("KisToolTransformLiquify") }
                ToolChip { visible: touchStudio.activeTool === "transform"; label: "Mesh"; onClicked: touchStudio.selectTransformMode("KisToolTransformMesh") }
                ToolChip { visible: touchStudio.activeTool === "transform"; label: "Flip H"; onClicked: touchStudio.triggerAction("mirrorNodeX") }
                ToolChip { visible: touchStudio.activeTool === "transform"; label: "Flip V"; onClicked: touchStudio.triggerAction("mirrorNodeY") }
                ToolChip { visible: touchStudio.activeTool === "transform"; label: "90°"; onClicked: touchStudio.triggerAction("rotateLayerCW90") }
                ToolChip { visible: touchStudio.activeTool === "transform"; active: touchStudio.toolOptionsVisible; label: "Options"; onClicked: touchStudio.toggleToolOptions() }
                ToolChip { visible: touchStudio.activeTool === "transform"; label: "Done"; primary: true; onClicked: { touchStudio.toolOptionsVisible = false; touchStudio.selectBrush() } }

                // SHAPES MODE (Infinite Painter-style 1-tap shape switcher)
                ToolChip { visible: touchStudio.activeTool === "shape"; active: touchStudio.activeNativeToolId === "KritaShape/KisToolLine"; label: "Line"; onClicked: touchStudio.selectNativeTool("KritaShape/KisToolLine", "shape") }
                ToolChip { visible: touchStudio.activeTool === "shape"; active: touchStudio.activeNativeToolId === "KritaShape/KisToolRectangle"; label: "Rect"; onClicked: touchStudio.selectNativeTool("KritaShape/KisToolRectangle", "shape") }
                ToolChip { visible: touchStudio.activeTool === "shape"; active: touchStudio.activeNativeToolId === "KritaShape/KisToolEllipse"; label: "Ellipse"; onClicked: touchStudio.selectNativeTool("KritaShape/KisToolEllipse", "shape") }
                ToolChip { visible: touchStudio.activeTool === "shape"; active: touchStudio.activeNativeToolId === "KisToolPath"; label: "Curve"; onClicked: touchStudio.selectNativeTool("KisToolPath", "shape") }
                ToolChip { visible: touchStudio.activeTool === "shape"; active: touchStudio.activeNativeToolId === "KisToolPolygon"; label: "Polygon"; onClicked: touchStudio.selectNativeTool("KisToolPolygon", "shape") }
                ToolChip { visible: touchStudio.activeTool === "shape"; active: touchStudio.activeNativeToolId === "KisToolPolyline"; label: "Polyline"; onClicked: touchStudio.selectNativeTool("KisToolPolyline", "shape") }
                ToolChip { visible: touchStudio.activeTool === "shape"; active: touchStudio.toolOptionsVisible; label: "Options"; onClicked: touchStudio.toggleToolOptions() }
                ToolChip { visible: touchStudio.activeTool === "shape"; label: "Done"; primary: true; onClicked: { touchStudio.toolOptionsVisible = false; touchStudio.selectBrush() } }

                // GRADIENT MODE
                Text {
                    visible: touchStudio.activeTool === "gradient"
                    text: "Gradient — Drag on canvas"
                    color: "#D0D0DE"
                    font.pixelSize: 12
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                }
                ToolChip { visible: touchStudio.activeTool === "gradient"; active: touchStudio.toolOptionsVisible; label: "Gradient Options"; onClicked: touchStudio.toggleToolOptions() }
                ToolChip { visible: touchStudio.activeTool === "gradient"; label: "Done"; primary: true; onClicked: { touchStudio.toolOptionsVisible = false; touchStudio.selectBrush() } }

                // ENCLOSE & FILL MODE
                Text {
                    visible: touchStudio.activeTool === "enclose_fill"
                    text: "Enclose & Fill — Lasso region"
                    color: "#D0D0DE"
                    font.pixelSize: 12
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                }
                ToolChip { visible: touchStudio.activeTool === "enclose_fill"; active: touchStudio.toolOptionsVisible; label: "Fill Options"; onClicked: touchStudio.toggleToolOptions() }
                ToolChip { visible: touchStudio.activeTool === "enclose_fill"; label: "Done"; primary: true; onClicked: { touchStudio.toolOptionsVisible = false; touchStudio.selectBrush() } }

                // SMART PATCH MODE
                Text {
                    visible: touchStudio.activeTool === "smart_patch"
                    text: "Smart Patch — Paint over object to remove"
                    color: "#D0D0DE"
                    font.pixelSize: 12
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                }
                ToolChip { visible: touchStudio.activeTool === "smart_patch"; active: touchStudio.toolOptionsVisible; label: "Patch Options"; onClicked: touchStudio.toggleToolOptions() }
                ToolChip { visible: touchStudio.activeTool === "smart_patch"; label: "Done"; primary: true; onClicked: { touchStudio.toolOptionsVisible = false; touchStudio.selectBrush() } }

                // FILL / COLORDROP MODE
                Text {
                    visible: touchStudio.activeTool === "fill"
                    text: "ColorDrop Fill — Tap region"
                    color: "#D0D0DE"
                    font.pixelSize: 12
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                }
                ToolChip { visible: touchStudio.activeTool === "fill"; active: touchStudio.toolOptionsVisible; label: "Fill Options"; onClicked: touchStudio.toggleToolOptions() }
                ToolChip { visible: touchStudio.activeTool === "fill"; label: "Done"; primary: true; onClicked: { touchStudio.toolOptionsVisible = false; touchStudio.selectBrush() } }

                // CROP MODE
                Text {
                    visible: touchStudio.activeTool === "crop"
                    text: "Crop — Drag handles, double-tap to apply"
                    color: "#D0D0DE"
                    font.pixelSize: 12
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                }
                ToolChip { visible: touchStudio.activeTool === "crop"; active: touchStudio.toolOptionsVisible; label: "Options"; onClicked: touchStudio.toggleToolOptions() }
                ToolChip { visible: touchStudio.activeTool === "crop"; label: "Done"; primary: true; onClicked: { touchStudio.toolOptionsVisible = false; touchStudio.selectBrush() } }

                // RADIAL SYMMETRY / MULTIBRUSH MODE
                Text {
                    visible: touchStudio.activeTool === "multibrush"
                    text: "Radial Symmetry"
                    color: "#D0D0DE"
                    font.pixelSize: 12
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                }
                ToolChip { visible: touchStudio.activeTool === "multibrush"; active: touchStudio.toolOptionsVisible; label: "Axes & Options"; onClicked: touchStudio.toggleToolOptions() }
                ToolChip { visible: touchStudio.activeTool === "multibrush"; label: "Done"; primary: true; onClicked: { touchStudio.toolOptionsVisible = false; touchStudio.selectBrush() } }

                // ASSISTANTS & GUIDES MODE
                Text {
                    visible: touchStudio.activeTool === "assistant"
                    text: "Assistants & Perspective Guides"
                    color: "#D0D0DE"
                    font.pixelSize: 12
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                }
                ToolChip { visible: touchStudio.activeTool === "assistant"; active: touchStudio.toolOptionsVisible; label: "Guide Options"; onClicked: touchStudio.toggleToolOptions() }
                ToolChip { visible: touchStudio.activeTool === "assistant"; label: "Done"; primary: true; onClicked: { touchStudio.toolOptionsVisible = false; touchStudio.selectBrush() } }

                // REFERENCE IMAGES MODE
                Text {
                    visible: touchStudio.activeTool === "reference"
                    text: "Reference Images"
                    color: "#D0D0DE"
                    font.pixelSize: 12
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                }
                ToolChip { visible: touchStudio.activeTool === "reference"; label: "Paste Ref"; onClicked: touchStudio.triggerAction("paste_as_reference") }
                ToolChip { visible: touchStudio.activeTool === "reference"; active: touchStudio.toolOptionsVisible; label: "Load & Options"; onClicked: touchStudio.toggleToolOptions() }
                ToolChip { visible: touchStudio.activeTool === "reference"; label: "Done"; primary: true; onClicked: { touchStudio.toolOptionsVisible = false; touchStudio.selectBrush() } }

                // TEXT TOOL MODE
                Text {
                    visible: touchStudio.activeTool === "text"
                    text: "Text Tool — Drag box on canvas"
                    color: "#D0D0DE"
                    font.pixelSize: 12
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                }
                ToolChip { visible: touchStudio.activeTool === "text"; active: touchStudio.toolOptionsVisible; label: "Text Options"; onClicked: touchStudio.toggleToolOptions() }
                ToolChip { visible: touchStudio.activeTool === "text"; label: "Done"; primary: true; onClicked: { touchStudio.toolOptionsVisible = false; touchStudio.selectBrush() } }
            }
        }
    }
}
