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

    readonly property bool compact: root.width < 680
    readonly property bool ultraCompact: root.width < 460
    readonly property color barBg: "#EB17171F"
    readonly property color barBorder: "#33FFFFFF"
    readonly property color accentColor: "#3D8BFF"
    readonly property color activeBg: "#333D8BFF"

    component HudButton: Rectangle {
        id: btn
        property string label: ""
        property string iconName: ""
        property bool active: false
        property bool iconOnly: false
        property bool hideLabel: false
        signal clicked()

        readonly property bool showText: !iconOnly && !hideLabel && label.length > 0
        implicitWidth: showText
                       ? Math.max(root.ultraCompact ? 34 : 42, contentRow.implicitWidth + (root.ultraCompact ? 10 : 16))
                       : (root.ultraCompact ? 32 : 38)
        implicitHeight: root.ultraCompact ? 34 : 38
        radius: root.ultraCompact ? 8 : 10
        color: area.pressed ? "#44FFFFFF" : (active ? root.activeBg : "transparent")
        border.width: active ? 1 : 0
        border.color: active ? root.accentColor : "transparent"

        RowLayout {
            id: contentRow
            anchors.centerIn: parent
            spacing: root.ultraCompact ? 2 : 5

            Image {
                visible: btn.iconName.length > 0
                Layout.preferredWidth: root.ultraCompact ? 16 : 19
                Layout.preferredHeight: root.ultraCompact ? 16 : 19
                sourceSize: Qt.size(38, 38)
                source: btn.iconName.length > 0
                        ? ("image://touchstudio/icon/" + btn.iconName + "/" + (btn.active ? "3D8BFF" : "EAEAF0"))
                        : ""
                smooth: true
            }
            Text {
                visible: btn.showText
                text: btn.label
                color: btn.active ? "#FFFFFF" : "#EAEAF0"
                font.pixelSize: root.ultraCompact ? 10 : 12
                font.weight: btn.active ? Font.DemiBold : Font.Medium
            }
        }

        MouseArea {
            id: area
            anchors.fill: parent
            onClicked: btn.clicked()
        }
    }

    // Single Unified Floating Top Bar (Responsive for Phones, Small Tablets & Large Tablets)
    Rectangle {
        anchors.fill: parent
        radius: root.ultraCompact ? 12 : 15
        color: root.barBg
        border.width: 1
        border.color: root.barBorder

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: root.ultraCompact ? 5 : 8
            anchors.rightMargin: root.ultraCompact ? 5 : 8
            spacing: root.ultraCompact ? 2 : 4

            // Vertical drag grip to move Top Bar up/down (hidden on narrow phones to save space)
            Item {
                visible: !root.ultraCompact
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

            // LEFT GROUP: Menu + Studio Tools/Effects
            HudButton {
                iconName: "menu"
                label: "Menu"
                hideLabel: root.compact
                active: touchStudio.wrenchOpen
                onClicked: touchStudio.wrenchOpen = !touchStudio.wrenchOpen
            }
            HudButton {
                iconName: "tools"
                label: "Tools"
                hideLabel: root.compact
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
                hideLabel: root.compact
                active: touchStudio.activeTool === "brush" || touchStudio.activePopover === "brushes"
                onClicked: touchStudio.selectBrush()
            }
            HudButton {
                iconName: "smudge"
                iconOnly: true
                active: touchStudio.activeTool === "smudge"
                onClicked: touchStudio.selectSmudge()
            }
            HudButton {
                iconName: "eraser"
                iconOnly: true
                active: touchStudio.activeTool === "eraser"
                onClicked: touchStudio.selectEraser()
            }
            // On narrow phones (< 460dp), Fill & Eyedropper live in ToolsPopover so TopBar never clips!
            HudButton {
                visible: !root.ultraCompact
                iconName: "fill"
                iconOnly: true
                active: touchStudio.activeTool === "fill"
                onClicked: touchStudio.selectFillTool()
            }
            HudButton {
                visible: !root.ultraCompact
                iconName: "eyedropper"
                iconOnly: true
                active: touchStudio.activeTool === "eyedropper"
                onClicked: touchStudio.selectEyedropper()
            }

            Rectangle { visible: !root.ultraCompact; width: 1; height: 20; color: "#22FFFFFF" }

            // Brush Size Popdown Button
            HudButton {
                iconName: root.ultraCompact ? "" : "size"
                label: Math.round(touchStudio.brushSize) + (root.ultraCompact ? "" : "px")
                active: touchStudio.activePopover === "size"
                onClicked: touchStudio.toggleSizePopover()
            }

            // Brush Opacity Popdown Button
            HudButton {
                iconName: root.ultraCompact ? "" : "opacity"
                label: Math.round(touchStudio.brushOpacity * 100) + "%"
                active: touchStudio.activePopover === "opacity"
                onClicked: touchStudio.toggleOpacityPopover()
            }

            Rectangle { visible: !root.ultraCompact; width: 1; height: 20; color: "#22FFFFFF" }

            HudButton {
                iconName: "layers"
                label: "Layers"
                hideLabel: root.compact
                active: touchStudio.activePopover === "layers"
                onClicked: touchStudio.toggleLayersPanel()
            }

            // Color Dot Swatch
            Item {
                implicitWidth: root.ultraCompact ? 32 : 40
                implicitHeight: root.ultraCompact ? 34 : 38

                Rectangle {
                    anchors.centerIn: parent
                    width: root.ultraCompact ? 24 : 28
                    height: root.ultraCompact ? 24 : 28
                    radius: width / 2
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
