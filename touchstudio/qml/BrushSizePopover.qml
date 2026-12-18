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
                Text {
                    text: "Brush Size"
                    color: "#F4F4FA"
                    font.pixelSize: 14
                    font.bold: true
                    Layout.fillWidth: true
                }
                Text {
                    text: Math.round(touchStudio.brushSize) + " px"
                    color: root.accent
                    font.pixelSize: 14
                    font.bold: true
                }
            }

            // Horizontal Logarithmic Size Slider
            Item {
                Layout.fillWidth: true
                height: 30

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: 10
                    radius: 5
                    color: "#26FFFFFF"

                    Rectangle {
                        width: Math.max(10, parent.width * touchStudio.brushSizeNorm)
                        height: parent.height
                        radius: 5
                        color: root.accent
                    }

                    Rectangle {
                        width: 22; height: 22; radius: 11
                        anchors.verticalCenter: parent.verticalCenter
                        x: Math.max(0, Math.min(parent.width - width, parent.width * touchStudio.brushSizeNorm - width / 2))
                        color: "#FFFFFF"
                        border.width: 2; border.color: root.accent
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    preventStealing: true
                    function updateX(mx) {
                        touchStudio.brushSizeNorm = Math.max(0.0, Math.min(1.0, mx / width))
                    }
                    onPressed: updateX(mouse.x)
                    onPositionChanged: if (pressed) updateX(mouse.x)
                }
            }

            // Quick Size Presets
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Repeater {
                    model: [4, 15, 40, 120, 300]
                    Rectangle {
                        Layout.fillWidth: true
                        height: 32
                        radius: 8
                        color: pArea.pressed ? "#38FFFFFF" : "#18FFFFFF"
                        Text {
                            anchors.centerIn: parent
                            text: modelData + "px"
                            color: "#EFEFF6"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }
                        MouseArea {
                            id: pArea
                            anchors.fill: parent
                            onClicked: touchStudio.brushSize = modelData
                        }
                    }
                }
            }
        }
    }
}
