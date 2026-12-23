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

    readonly property color accent: "#3D8BFF"

    Rectangle {
        anchors.fill: parent
        radius: 16
        color: "#F217171F"
        border.width: 1
        border.color: "#33FFFFFF"

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: "Undo History"
                    color: "#F4F4FA"
                    font.pixelSize: 15
                    font.bold: true
                    Layout.fillWidth: true
                }

                Rectangle {
                    Layout.preferredWidth: 32; Layout.preferredHeight: 32; radius: 8
                    color: closeArea.pressed ? "#33FFFFFF" : "#18FFFFFF"
                    Image {
                        anchors.centerIn: parent
                        width: 14; height: 14; sourceSize: Qt.size(28, 28)
                        source: "image://touchstudio/icon/close/C8C8D6"
                    }
                    MouseArea { id: closeArea; anchors.fill: parent; onClicked: touchStudio.closePopover() }
                }
            }

            Text {
                visible: touchStudio.undoHistory.length <= 1
                text: "Draw or edit on canvas to build undo history."
                color: "#8E8EA4"
                font.pixelSize: 11
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            ListView {
                id: historyList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 4
                flickDeceleration: 1800
                maximumFlickVelocity: 4000
                boundsBehavior: Flickable.DragOverBounds
                model: touchStudio.undoHistory

                delegate: Rectangle {
                    width: historyList.width
                    height: 40
                    radius: 9
                    readonly property bool isCur: modelData.isCurrent === true
                    readonly property bool isUndone: modelData.isUndone === true
                    color: rowTap.pressed
                           ? "#38FFFFFF"
                           : (isCur ? "#333D8BFF" : (isUndone ? "#0CFFFFFF" : "#18FFFFFF"))
                    border.width: isCur ? 1 : 0
                    border.color: root.accent

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 8

                        Rectangle {
                            width: 7; height: 7; radius: 4
                            color: isCur ? root.accent : (isUndone ? "#4A4A5E" : "#8E8EA4")
                        }

                        Text {
                            text: modelData.text || ""
                            color: isCur ? "#FFFFFF" : (isUndone ? "#76768A" : "#E8E8F2")
                            font.pixelSize: 12
                            font.bold: isCur
                            font.italic: isUndone
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        Text {
                            visible: isCur
                            text: "NOW"
                            color: "#8CC0FF"
                            font.pixelSize: 9
                            font.bold: true
                        }
                    }

                    TapHandler {
                        id: rowTap
                        onTapped: touchStudio.setUndoIndex(modelData.index)
                    }
                }
            }
        }
    }
}
