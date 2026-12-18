/*
 * SPDX-FileCopyrightText: 2026 Krita Mobile Touch Studio Contributors
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

import QtQuick 2.15
import QtQuick.Layouts 1.15

Item {
    anchors.fill: parent

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: switchArea.pressed ? "#2B74E0" : (touchStudio.wrenchOpen ? "#EE3D8BFF" : "#E6181820")
        border.width: 1
        border.color: "#38FFFFFF"

        RowLayout {
            anchors.centerIn: parent
            spacing: 5

            Image {
                Layout.preferredWidth: 14
                Layout.preferredHeight: 14
                sourceSize: Qt.size(28, 28)
                source: "image://touchstudio/icon/menu/FFFFFF"
                smooth: true
            }
            Text {
                text: "Menu"
                color: "#FFFFFF"
                font.pixelSize: 12
                font.bold: true
            }
        }

        MouseArea {
            id: switchArea
            anchors.fill: parent
            onClicked: touchStudio.wrenchOpen = !touchStudio.wrenchOpen
        }
    }
}
