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

    component ToolTile: Rectangle {
        id: tile
        property string title: ""
        property string subtitle: ""
        property bool active: false
        signal clicked()

        Layout.fillWidth: true
        implicitHeight: 46
        radius: 11
        color: tArea.pressed ? "#38FFFFFF" : (active ? "#333D8BFF" : "#15FFFFFF")
        border.width: active ? 1 : 0
        border.color: root.accent

        ColumnLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 1
            Item { Layout.fillHeight: true }
            Text {
                text: tile.title
                color: tile.active ? "#FFFFFF" : "#EFEFF6"
                font.pixelSize: 12
                font.weight: tile.active ? Font.Bold : Font.Medium
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            Text {
                visible: tile.subtitle.length > 0
                text: tile.subtitle
                color: tile.active ? "#A8CCFF" : "#8C8CA2"
                font.pixelSize: 10
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            Item { Layout.fillHeight: true }
        }

        MouseArea {
            id: tArea
            anchors.fill: parent
            onClicked: tile.clicked()
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: 18
        color: "#F217171F"
        border.width: 1
        border.color: "#33FFFFFF"

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 10

            // Header
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "Studio Tools & Symmetry"
                    color: "#F4F4FA"
                    font.pixelSize: 16
                    font.bold: true
                    Layout.fillWidth: true
                }
                Rectangle {
                    Layout.preferredWidth: 36; Layout.preferredHeight: 36; radius: 9
                    color: closeArea.pressed ? "#33FFFFFF" : "#18FFFFFF"
                    Image {
                        anchors.centerIn: parent
                        width: 16; height: 16; sourceSize: Qt.size(32, 32)
                        source: "image://touchstudio/icon/close/C8C8D6"
                    }
                    MouseArea { id: closeArea; anchors.fill: parent; onClicked: touchStudio.closePopover() }
                }
            }

            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: width
                contentHeight: toolsCol.implicitHeight
                clip: true

                ColumnLayout {
                    id: toolsCol
                    width: parent.width
                    spacing: 10

            // SYMMETRY & GUIDES (Infinite Painter style)
            Text { text: "SYMMETRY & GUIDES"; color: "#7E7E94"; font.pixelSize: 10; font.bold: true }

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                rowSpacing: 6
                columnSpacing: 6

                ToolTile {
                    title: "Mirror Horizontal"
                    subtitle: touchStudio.mirrorHorizontal ? "Active" : "Vertical axis"
                    active: touchStudio.mirrorHorizontal
                    onClicked: touchStudio.toggleMirrorHorizontal()
                }
                ToolTile {
                    title: "Mirror Vertical"
                    subtitle: touchStudio.mirrorVertical ? "Active" : "Horizontal axis"
                    active: touchStudio.mirrorVertical
                    onClicked: touchStudio.toggleMirrorVertical()
                }
                ToolTile {
                    title: "Radial Symmetry"
                    subtitle: "Multibrush / Kaleidoscope"
                    active: touchStudio.activeTool === "multibrush"
                    onClicked: touchStudio.selectMultibrushTool()
                }
                ToolTile {
                    title: "Assistants & Guides"
                    subtitle: "Perspective / Rulers"
                    active: touchStudio.activeTool === "assistant"
                    onClicked: touchStudio.selectAssistantTool()
                }
                ToolTile {
                    Layout.columnSpan: 2
                    title: "Wrap-Around Pattern Mode"
                    subtitle: touchStudio.wrapAroundMode ? "Seamless tiling ON" : "Tile canvas seamlessly"
                    active: touchStudio.wrapAroundMode
                    onClicked: touchStudio.toggleWrapAroundMode()
                }
            }

            // EDITING & STUDIO TOOLS
            Text { text: "EDIT & STUDIO"; color: "#7E7E94"; font.pixelSize: 10; font.bold: true }

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                rowSpacing: 6
                columnSpacing: 6

                ToolTile {
                    title: "ColorDrop Fill"
                    subtitle: "Tap region to fill"
                    active: touchStudio.activeTool === "fill"
                    onClicked: touchStudio.selectFillTool()
                }
                ToolTile {
                    title: "Eyedropper"
                    subtitle: "Sample color"
                    active: touchStudio.activeTool === "eyedropper"
                    onClicked: touchStudio.selectEyedropper()
                }
                ToolTile {
                    title: "Selection"
                    subtitle: "Freehand / Rect / Auto"
                    active: touchStudio.activeTool === "selection"
                    onClicked: touchStudio.selectSelectionTool()
                }
                ToolTile {
                    title: "Transform"
                    subtitle: "Free / Warp / Liquify"
                    active: touchStudio.activeTool === "transform"
                    onClicked: touchStudio.selectTransformTool()
                }
                ToolTile {
                    title: "Adjustments"
                    subtitle: "HSL / Curves / Blur"
                    onClicked: touchStudio.toggleAdjustmentsPanel()
                }
                ToolTile {
                    title: "Crop Canvas"
                    subtitle: "Drag handles"
                    active: touchStudio.activeTool === "crop"
                    onClicked: touchStudio.selectCropTool()
                }
                ToolTile {
                    title: "Animation Assist"
                    subtitle: touchStudio.animationAssistVisible ? "Timeline ON" : "Timeline OFF"
                    active: touchStudio.animationAssistVisible
                    onClicked: {
                        touchStudio.animationAssistVisible = !touchStudio.animationAssistVisible
                        touchStudio.closePopover()
                    }
                }
                ToolTile {
                    title: "Reference Images"
                    subtitle: "Pin on canvas"
                    onClicked: touchStudio.selectReferenceTool()
                }
                ToolTile {
                    title: "Tool Options"
                    subtitle: touchStudio.toolOptionsVisible ? "Drawer ON" : "Native Krita panel"
                    active: touchStudio.toolOptionsVisible
                    onClicked: touchStudio.toggleToolOptions()
                }
                ToolTile {
                    title: "Hide HUD"
                    subtitle: "Fullscreen canvas"
                    onClicked: touchStudio.hudVisible = false
                }
            }
                }
            }
        }
    }
}
