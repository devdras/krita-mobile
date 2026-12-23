/*
 * SPDX-FileCopyrightText: 2026 Krita Touch Contributors
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

import QtQuick 2.15
import QtQuick.Layouts 1.15

Item {
    id: root
    anchors.fill: parent

    readonly property bool isVertical: touchStudio.dockEdge === "left"
                                       || touchStudio.dockEdge === "right"
                                       || (touchStudio.dockEdge === "float" && touchStudio.floatVertical)
    readonly property bool compact: !isVertical && root.width < 680
    readonly property bool ultraCompact: !isVertical && root.width < 460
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

        readonly property bool showText: !root.isVertical && !iconOnly && !hideLabel && label.length > 0
        readonly property bool showVerticalBadge: root.isVertical && iconName.length === 0 && label.length > 0
        implicitWidth: root.isVertical
                       ? 42
                       : (showText
                          ? Math.max(root.ultraCompact ? 34 : 42, contentRow.implicitWidth + (root.ultraCompact ? 10 : 16))
                          : (root.ultraCompact ? 32 : 38))
        implicitHeight: root.isVertical ? 38 : (root.ultraCompact ? 34 : 38)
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
                visible: btn.showText || btn.showVerticalBadge
                text: btn.label
                color: btn.active ? "#FFFFFF" : "#EAEAF0"
                font.pixelSize: (root.ultraCompact || root.isVertical) ? 10 : 12
                font.weight: btn.active ? Font.DemiBold : Font.Medium
            }
        }

        MouseArea {
            id: area
            anchors.fill: parent
            onClicked: btn.clicked()
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: root.ultraCompact ? 12 : 15
        color: root.barBg
        border.width: 1
        border.color: root.barBorder

        // ============================================================
        // HORIZONTAL TOP DOCK (dockEdge === "top")
        // ============================================================
        RowLayout {
            visible: !root.isVertical
            anchors.fill: parent
            anchors.leftMargin: root.ultraCompact ? 5 : 8
            anchors.rightMargin: root.ultraCompact ? 5 : 8
            spacing: root.ultraCompact ? 2 : 4

            // Generous 28dp drag grip: slide vertically OR drag to Top/Bottom/Left/Right edge to dock!
            Item {
                id: hGrip
                implicitWidth: root.ultraCompact ? 24 : 28
                implicitHeight: 38
                Image {
                    anchors.centerIn: parent
                    width: 14; height: 10; sourceSize: Qt.size(28, 20)
                    source: "image://touchstudio/icon/grip/8E8EA4"
                }
                MouseArea {
                    anchors.fill: parent
                    preventStealing: true
                    property real pressX: 0
                    property real pressY: 0
                    onPressed: (mouse) => {
                        pressX = mouse.x
                        pressY = mouse.y
                        touchStudio.beginDockDrag(0, 0)
                    }
                    onPositionChanged: (mouse) => {
                        if (pressed) {
                            var dx = Math.round(mouse.x - pressX)
                            var dy = Math.round(mouse.y - pressY)
                            if (Math.abs(dx) >= 2 || Math.abs(dy) >= 2) {
                                touchStudio.moveTopBarFree(dx, dy)
                            }
                        }
                    }
                    onReleased: (mouse) => {
                        touchStudio.endDockDrag(0, 0)
                    }
                }
            }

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

            Item { Layout.fillWidth: true }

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

            HudButton {
                iconName: root.ultraCompact ? "" : "size"
                label: Math.round(touchStudio.brushSize) + (root.ultraCompact ? "" : "px")
                active: touchStudio.activePopover === "size"
                onClicked: touchStudio.toggleSizePopover()
            }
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

            Item {
                implicitWidth: root.ultraCompact ? 32 : 40
                implicitHeight: root.ultraCompact ? 34 : 38

                Rectangle {
                    anchors.centerIn: parent
                    width: root.ultraCompact ? 24 : 28
                    height: root.ultraCompact ? 24 : 28
                    radius: root.ultraCompact ? 12 : 14
                    color: touchStudio.foregroundColor
                    border.width: 2.5
                    border.color: touchStudio.activePopover === "color" ? root.accentColor : "#E8E8F0"
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: touchStudio.toggleColorPanel()
                }
            }
        }

        // ============================================================
        // VERTICAL SIDE DOCK (dockEdge === "left" || "right")
        // ============================================================
        Flickable {
            visible: root.isVertical
            anchors.fill: parent
            anchors.topMargin: 6
            anchors.bottomMargin: 6
            contentWidth: width
            contentHeight: vCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.DragOverBounds

            ColumnLayout {
                id: vCol
                width: parent.width
                spacing: 4

                // Generous drag grip: drag to Top / Bottom / opposite Side edge!
                Item {
                    id: vGrip
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: 42
                    implicitHeight: 30
                    Image {
                        anchors.centerIn: parent
                        width: 14; height: 10; sourceSize: Qt.size(28, 20)
                        source: "image://touchstudio/icon/grip/8E8EA4"
                    }
                    MouseArea {
                        anchors.fill: parent
                        preventStealing: true
                        property real pressX: 0
                        property real pressY: 0
                        onPressed: (mouse) => {
                            pressX = mouse.x
                            pressY = mouse.y
                            touchStudio.beginDockDrag(0, 0)
                        }
                        onPositionChanged: (mouse) => {
                            if (pressed) {
                                var dx = Math.round(mouse.x - pressX)
                                var dy = Math.round(mouse.y - pressY)
                                if (Math.abs(dx) >= 2 || Math.abs(dy) >= 2) {
                                    touchStudio.moveTopBarFree(dx, dy)
                                }
                            }
                        }
                        onReleased: (mouse) => {
                            touchStudio.endDockDrag(0, 0)
                        }
                    }
                }

                HudButton {
                    Layout.alignment: Qt.AlignHCenter
                    iconName: "menu"
                    active: touchStudio.wrenchOpen
                    onClicked: touchStudio.wrenchOpen = !touchStudio.wrenchOpen
                }
                HudButton {
                    Layout.alignment: Qt.AlignHCenter
                    iconName: "tools"
                    active: touchStudio.activePopover === "tools"
                            || touchStudio.activePopover === "adjustments"
                            || touchStudio.mirrorHorizontal
                            || touchStudio.mirrorVertical
                            || touchStudio.wrapAroundMode
                    onClicked: touchStudio.toggleToolsPanel()
                }

                Rectangle { Layout.alignment: Qt.AlignHCenter; width: 24; height: 1; color: "#22FFFFFF" }

                HudButton {
                    Layout.alignment: Qt.AlignHCenter
                    iconName: "brush"
                    active: touchStudio.activeTool === "brush" || touchStudio.activePopover === "brushes"
                    onClicked: touchStudio.selectBrush()
                }
                HudButton {
                    Layout.alignment: Qt.AlignHCenter
                    iconName: "smudge"
                    active: touchStudio.activeTool === "smudge"
                    onClicked: touchStudio.selectSmudge()
                }
                HudButton {
                    Layout.alignment: Qt.AlignHCenter
                    iconName: "eraser"
                    active: touchStudio.activeTool === "eraser"
                    onClicked: touchStudio.selectEraser()
                }
                HudButton {
                    Layout.alignment: Qt.AlignHCenter
                    iconName: "fill"
                    active: touchStudio.activeTool === "fill"
                    onClicked: touchStudio.selectFillTool()
                }
                HudButton {
                    Layout.alignment: Qt.AlignHCenter
                    iconName: "eyedropper"
                    active: touchStudio.activeTool === "eyedropper"
                    onClicked: touchStudio.selectEyedropper()
                }

                Rectangle { Layout.alignment: Qt.AlignHCenter; width: 24; height: 1; color: "#22FFFFFF" }

                HudButton {
                    Layout.alignment: Qt.AlignHCenter
                    label: Math.round(touchStudio.brushSize) + "px"
                    active: touchStudio.activePopover === "size"
                    onClicked: touchStudio.toggleSizePopover()
                }
                HudButton {
                    Layout.alignment: Qt.AlignHCenter
                    label: Math.round(touchStudio.brushOpacity * 100) + "%"
                    active: touchStudio.activePopover === "opacity"
                    onClicked: touchStudio.toggleOpacityPopover()
                }

                Rectangle { Layout.alignment: Qt.AlignHCenter; width: 24; height: 1; color: "#22FFFFFF" }

                HudButton {
                    Layout.alignment: Qt.AlignHCenter
                    iconName: "layers"
                    active: touchStudio.activePopover === "layers"
                    onClicked: touchStudio.toggleLayersPanel()
                }

                Item {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: 42
                    implicitHeight: 40

                    Rectangle {
                        anchors.centerIn: parent
                        width: 28; height: 28; radius: 14
                        color: touchStudio.foregroundColor
                        border.width: 2.5
                        border.color: touchStudio.activePopover === "color" ? root.accentColor : "#E8E8F0"
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: touchStudio.toggleColorPanel()
                    }
                }
            }
        }
    }
}
