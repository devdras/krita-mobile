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

    readonly property color pillBg: "#E6181820"
    readonly property color pillBorder: "#33FFFFFF"
    readonly property color accentColor: "#3D8BFF"

    Rectangle {
        anchors.fill: parent
        radius: 18
        color: root.pillBg
        border.width: 1
        border.color: root.pillBorder

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 7
            spacing: 6

            // Drag Grip Handle (reposition sidebar anywhere on canvas)
            Item {
                Layout.fillWidth: true
                height: 22

                Image {
                    anchors.centerIn: parent
                    width: 20; height: 14; sourceSize: Qt.size(40, 28)
                    source: "image://touchstudio/icon/grip/8E8EA4"
                }

                MouseArea {
                    anchors.fill: parent
                    preventStealing: true
                    property real lastX: 0
                    property real lastY: 0
                    onPressed: { lastX = mouse.x; lastY = mouse.y }
                    onPositionChanged: {
                        if (pressed) {
                            var dx = Math.round(mouse.x - lastX)
                            var dy = Math.round(mouse.y - lastY)
                            if (Math.abs(dx) >= 2 || Math.abs(dy) >= 2) {
                                touchStudio.moveSideBar(dx, dy)
                            }
                        }
                    }
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Math.round(touchStudio.brushSize) + "px"
                color: sizeDrag.pressed ? "#FFFFFF" : "#B8B8C6"
                font.pixelSize: 10
                font.bold: sizeDrag.pressed
            }

            // Vertical Brush Size Slider (Logarithmic 1..1000 px)
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 72

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: 14
                    radius: 7
                    color: "#26FFFFFF"

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: Math.max(10, parent.height * touchStudio.brushSizeNorm)
                        radius: 7
                        color: root.accentColor
                    }

                    Rectangle {
                        width: 22
                        height: 12
                        radius: 6
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: Math.max(0, Math.min(parent.height - height,
                                   parent.height * (1.0 - touchStudio.brushSizeNorm) - height / 2))
                        color: "#F5F5FA"
                        border.width: 1
                        border.color: "#44000000"
                    }
                }

                MouseArea {
                    id: sizeDrag
                    anchors.fill: parent
                    preventStealing: true
                    function updateFromY(mouseY) {
                        var norm = 1.0 - Math.max(0.0, Math.min(1.0, mouseY / height))
                        touchStudio.brushSizeNorm = norm
                    }
                    onPressed: updateFromY(mouse.y)
                    onPositionChanged: if (pressed) updateFromY(mouse.y)
                }
            }

            // Quick Eyedropper + Radial Quick Menu Buttons
            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                width: 40
                height: 32
                radius: 9
                color: eyeArea.pressed
                       ? "#44FFFFFF"
                       : (touchStudio.activeTool === "eyedropper" ? "#333D8BFF" : "#1CFFFFFF")
                border.width: touchStudio.activeTool === "eyedropper" ? 1 : 0
                border.color: root.accentColor

                Image {
                    anchors.centerIn: parent
                    width: 18; height: 18; sourceSize: Qt.size(36, 36)
                    source: "image://touchstudio/icon/eyedropper/" + (touchStudio.activeTool === "eyedropper" ? "3D8BFF" : "EAEAF0")
                }

                MouseArea {
                    id: eyeArea
                    anchors.fill: parent
                    onClicked: touchStudio.selectEyedropper()
                }
            }

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                width: 40
                height: 30
                radius: 9
                color: radArea.pressed
                       ? "#44FFFFFF"
                       : (touchStudio.activePopover === "radial" ? "#333D8BFF" : "#14FFFFFF")
                border.width: touchStudio.activePopover === "radial" ? 1 : 0
                border.color: root.accentColor

                Image {
                    anchors.centerIn: parent
                    width: 17; height: 17; sourceSize: Qt.size(34, 34)
                    source: "image://touchstudio/icon/radial/" + (touchStudio.activePopover === "radial" ? "3D8BFF" : "C8C8D8")
                }

                MouseArea {
                    id: radArea
                    anchors.fill: parent
                    onClicked: touchStudio.toggleRadialMenu()
                }
            }

            // Vertical Opacity Slider (0..100%)
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 72

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: 14
                    radius: 7
                    color: "#26FFFFFF"

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: Math.max(10, parent.height * touchStudio.brushOpacity)
                        radius: 7
                        color: "#D8D8E6"
                    }

                    Rectangle {
                        width: 22
                        height: 12
                        radius: 6
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: Math.max(0, Math.min(parent.height - height,
                                   parent.height * (1.0 - touchStudio.brushOpacity) - height / 2))
                        color: "#F5F5FA"
                        border.width: 1
                        border.color: "#44000000"
                    }
                }

                MouseArea {
                    id: opacityDrag
                    anchors.fill: parent
                    preventStealing: true
                    function updateFromY(mouseY) {
                        var v = 1.0 - Math.max(0.0, Math.min(1.0, mouseY / height))
                        touchStudio.brushOpacity = v
                    }
                    onPressed: updateFromY(mouse.y)
                    onPositionChanged: if (pressed) updateFromY(mouse.y)
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Math.round(touchStudio.brushOpacity * 100) + "%"
                color: opacityDrag.pressed ? "#FFFFFF" : "#B8B8C6"
                font.pixelSize: 10
                font.bold: opacityDrag.pressed
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: "#22FFFFFF" }

            // Undo Button
            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                width: 40; height: 36; radius: 10
                color: undoArea.pressed ? "#44FFFFFF" : "transparent"

                Image {
                    anchors.centerIn: parent
                    width: 20; height: 20; sourceSize: Qt.size(40, 40)
                    source: "image://touchstudio/icon/undo/EAEAF0"
                }
                MouseArea { id: undoArea; anchors.fill: parent; onClicked: touchStudio.triggerUndo() }
            }

            // Redo Button
            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                width: 40; height: 36; radius: 10
                color: redoArea.pressed ? "#44FFFFFF" : "transparent"

                Image {
                    anchors.centerIn: parent
                    width: 20; height: 20; sourceSize: Qt.size(40, 40)
                    source: "image://touchstudio/icon/redo/EAEAF0"
                }
                MouseArea { id: redoArea; anchors.fill: parent; onClicked: touchStudio.triggerRedo() }
            }
        }
    }
}
