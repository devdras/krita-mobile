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

    Rectangle {
        anchors.fill: parent
        radius: 16
        color: "#F217171F"
        border.width: 1
        border.color: "#33FFFFFF"

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                Text { text: "Opacity"; color: "#F4F4FA"; font.pixelSize: 14; font.bold: true; Layout.fillWidth: true }
                Text { text: Math.round(touchStudio.brushOpacity * 100) + "%"; color: root.accent; font.pixelSize: 14; font.bold: true }
            }

            Item {
                Layout.fillWidth: true
                height: 28
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width; height: 10; radius: 5; color: "#26FFFFFF"
                    Rectangle { width: Math.max(10, parent.width * touchStudio.brushOpacity); height: parent.height; radius: 5; color: "#E0E0EE" }
                    Rectangle {
                        width: 22; height: 22; radius: 11
                        anchors.verticalCenter: parent.verticalCenter
                        x: Math.max(0, Math.min(parent.width - width, parent.width * touchStudio.brushOpacity - width / 2))
                        color: "#FFFFFF"; border.width: 2; border.color: root.accent
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    preventStealing: true
                    function updateX(mx) { touchStudio.brushOpacity = Math.max(0.01, Math.min(1.0, mx / width)) }
                    onPressed: updateX(mouse.x)
                    onPositionChanged: if (pressed) updateX(mouse.x)
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: [25, 50, 75, 100]
                    Rectangle {
                        Layout.fillWidth: true; height: 30; radius: 8
                        color: oArea.pressed ? "#38FFFFFF" : "#18FFFFFF"
                        Text { anchors.centerIn: parent; text: modelData + "%"; color: "#EFEFF6"; font.pixelSize: 11 }
                        MouseArea { id: oArea; anchors.fill: parent; onClicked: touchStudio.brushOpacity = modelData / 100.0 }
                    }
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: "#20FFFFFF" }

            RowLayout {
                Layout.fillWidth: true
                Text { text: "Flow"; color: "#B8B8C8"; font.pixelSize: 12; Layout.fillWidth: true }
                Text { text: Math.round(touchStudio.brushFlow * 100) + "%"; color: "#EFEFF6"; font.pixelSize: 12; font.bold: true }
            }

            Item {
                Layout.fillWidth: true
                height: 24
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width; height: 8; radius: 4; color: "#26FFFFFF"
                    Rectangle { width: Math.max(8, parent.width * touchStudio.brushFlow); height: parent.height; radius: 4; color: root.accent }
                }
                MouseArea {
                    anchors.fill: parent
                    preventStealing: true
                    function updateF(mx) { touchStudio.brushFlow = Math.max(0.01, Math.min(1.0, mx / width)) }
                    onPressed: updateF(mouse.x)
                    onPositionChanged: if (pressed) updateF(mouse.x)
                }
            }
        }
    }
}
