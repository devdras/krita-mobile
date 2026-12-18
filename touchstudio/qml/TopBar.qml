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

    readonly property color barBg: "#EB17171F"
    readonly property color barBorder: "#33FFFFFF"
    readonly property color accentColor: "#3D8BFF"
    readonly property color activeBg: "#333D8BFF"

    component HudButton: Rectangle {
        id: btn
        property string label: ""
        property string iconName: ""
        property bool active: false
        property bool compact: false
        signal clicked()

        implicitWidth: compact ? 40 : Math.max(44, contentRow.implicitWidth + 18)
        implicitHeight: 38
        radius: 10
        color: area.pressed ? "#44FFFFFF" : (active ? root.activeBg : "transparent")
        border.width: active ? 1 : 0
        border.color: active ? root.accentColor : "transparent"

        RowLayout {
            id: contentRow
            anchors.centerIn: parent
            spacing: 5

            Image {
                visible: btn.iconName.length > 0
                Layout.preferredWidth: 19
                Layout.preferredHeight: 19
                sourceSize: Qt.size(38, 38)
                source: btn.iconName.length > 0
                        ? ("image://touchstudio/icon/" + btn.iconName + "/" + (btn.active ? "3D8BFF" : "EAEAF0"))
                        : ""
                smooth: true
            }
            Text {
                visible: btn.label.length > 0
                text: btn.label
                color: btn.active ? "#FFFFFF" : "#EAEAF0"
                font.pixelSize: 12
                font.weight: btn.active ? Font.DemiBold : Font.Medium
            }
        }

        MouseArea {
            id: area
            anchors.fill: parent
            onClicked: btn.clicked()
        }
    }

    // Single Unified Floating Top Bar (Left & Right Aligned)
    Rectangle {
        anchors.fill: parent
        radius: 15
        color: root.barBg
        border.width: 1
        border.color: root.barBorder

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            spacing: 4

            // Vertical drag grip to move Top Bar up/down
            Item {
                implicitWidth: 20
                implicitHeight: 38
                Image {
                    anchors.centerIn: parent
                    width: 15; height: 11; sourceSize: Qt.size(30, 22)
                    source: "image://touchstudio/icon/grip/8E8EA4"
                }
                MouseArea {
                    anchors.fill: parent
                    preventStealing: true
                    property real lastY: 0
                    onPressed: lastY = mouse.y
                    onPositionChanged: {
                        if (pressed) {
                            var dy = Math.round(mouse.y - lastY)
                            if (Math.abs(dy) >= 2) touchStudio.moveTopBar(dy)
                        }
                    }
                }
            }

            // LEFT GROUP: Just 2 clean buttons — Menu + Studio Tools/Effects
            HudButton {
                iconName: "menu"
                label: "Menu"
                active: touchStudio.wrenchOpen
                onClicked: touchStudio.wrenchOpen = !touchStudio.wrenchOpen
            }
            HudButton {
                iconName: "tools"
                label: "Tools"
                active: touchStudio.activePopover === "tools"
                        || touchStudio.activePopover === "adjustments"
                        || touchStudio.mirrorHorizontal
                        || touchStudio.mirrorVertical
                        || touchStudio.wrapAroundMode
                onClicked: touchStudio.toggleToolsPanel()
            }

            // Center spacer pushing tool groups cleanly to left & right edges
            Item { Layout.fillWidth: true }

            // RIGHT GROUP: Brushes, Size/Opacity popdowns, Layers, Color
            HudButton {
                iconName: "brush"
                label: "Brush"
                active: touchStudio.activeTool === "brush" || touchStudio.activePopover === "brushes"
                onClicked: touchStudio.selectBrush()
            }
            HudButton {
                iconName: "smudge"
                compact: true
                active: touchStudio.activeTool === "smudge"
                onClicked: touchStudio.selectSmudge()
            }
            HudButton {
                iconName: "eraser"
                compact: true
                active: touchStudio.activeTool === "eraser"
                onClicked: touchStudio.selectEraser()
            }
            HudButton {
                iconName: "fill"
                compact: true
                active: touchStudio.activeTool === "fill"
                onClicked: touchStudio.selectFillTool()
            }
            HudButton {
                iconName: "eyedropper"
                compact: true
                active: touchStudio.activeTool === "eyedropper"
                onClicked: touchStudio.selectEyedropper()
            }

            Rectangle { width: 1; height: 22; color: "#22FFFFFF" }

            // Brush Size Popdown Button
            HudButton {
                iconName: "size"
                label: Math.round(touchStudio.brushSize) + "px"
                active: touchStudio.activePopover === "size"
                onClicked: touchStudio.toggleSizePopover()
            }

            // Brush Opacity Popdown Button
            HudButton {
                iconName: "opacity"
                label: Math.round(touchStudio.brushOpacity * 100) + "%"
                active: touchStudio.activePopover === "opacity"
                onClicked: touchStudio.toggleOpacityPopover()
            }

            Rectangle { width: 1; height: 22; color: "#22FFFFFF" }

            HudButton {
                iconName: "layers"
                label: "Layers"
                active: touchStudio.activePopover === "layers"
                onClicked: touchStudio.toggleLayersPanel()
            }

            // Color Dot Swatch
            Item {
                implicitWidth: 40
                implicitHeight: 38

                Rectangle {
                    anchors.centerIn: parent
                    width: 28
                    height: 28
                    radius: 14
                    color: touchStudio.foregroundColor
                    border.width: 2.5
                    border.color: (colorArea.pressed || touchStudio.activePopover === "color") ? root.accentColor : "#EAEAF0"
                }

                MouseArea {
                    id: colorArea
                    anchors.fill: parent
                    onClicked: touchStudio.toggleColorPanel()
                }
            }
        }
    }
}
