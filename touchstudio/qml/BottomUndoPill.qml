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

    Rectangle {
        anchors.fill: parent
        radius: 14
        color: "#DC17171F"
        border.width: 1
        border.color: "#30FFFFFF"

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 6
            anchors.rightMargin: 6
            spacing: 4

            // Generous 32dp drag handle using global screen coords (zero jitter!)
            Item {
                id: pillGrip
                implicitWidth: 32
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
                    onPressed: (mouse) => { pressX = mouse.x; pressY = mouse.y }
                    onPositionChanged: (mouse) => {
                        if (pressed) {
                            var dx = Math.round(mouse.x - pressX)
                            var dy = Math.round(mouse.y - pressY)
                            if (Math.abs(dx) >= 2 || Math.abs(dy) >= 2) {
                                touchStudio.moveSideBar(dx, dy)
                            }
                        }
                    }
                }
            }

            // Undo
            Rectangle {
                implicitWidth: 38; implicitHeight: 36; radius: 9
                color: undoArea.pressed ? "#44FFFFFF" : "transparent"
                Image {
                    anchors.centerIn: parent
                    width: 19; height: 19; sourceSize: Qt.size(38, 38)
                    source: "image://touchstudio/icon/undo/EAEAF0"
                }
                MouseArea { id: undoArea; anchors.fill: parent; onClicked: touchStudio.triggerUndo() }
            }

            // Redo
            Rectangle {
                implicitWidth: 36; implicitHeight: 36; radius: 9
                color: redoArea.pressed ? "#44FFFFFF" : "transparent"
                Image {
                    anchors.centerIn: parent
                    width: 19; height: 19; sourceSize: Qt.size(38, 38)
                    source: "image://touchstudio/icon/redo/EAEAF0"
                }
                MouseArea { id: redoArea; anchors.fill: parent; onClicked: touchStudio.triggerRedo() }
            }

            // Undo History selector (pick exact step to undo/redo to)
            Rectangle {
                implicitWidth: 36; implicitHeight: 36; radius: 9
                color: histArea.pressed ? "#44FFFFFF" : (touchStudio.activePopover === "history" ? "#333D8BFF" : "transparent")
                Image {
                    anchors.centerIn: parent
                    width: 18; height: 18; sourceSize: Qt.size(36, 36)
                    source: "image://touchstudio/icon/history/" + (touchStudio.activePopover === "history" ? "3D8BFF" : "C8C8D8")
                }
                MouseArea { id: histArea; anchors.fill: parent; onClicked: touchStudio.toggleUndoHistoryPopover() }
            }

            Rectangle { width: 1; height: 20; color: "#22FFFFFF" }

            // Radial Quick Menu
            Rectangle {
                implicitWidth: 36; implicitHeight: 36; radius: 9
                color: radArea.pressed ? "#44FFFFFF" : (touchStudio.activePopover === "radial" ? "#333D8BFF" : "transparent")
                Image {
                    anchors.centerIn: parent
                    width: 18; height: 18; sourceSize: Qt.size(36, 36)
                    source: "image://touchstudio/icon/radial/" + (touchStudio.activePopover === "radial" ? "3D8BFF" : "C8C8D8")
                }
                MouseArea { id: radArea; anchors.fill: parent; onClicked: touchStudio.toggleRadialMenu() }
            }
        }
    }
}
