/*
 * SPDX-FileCopyrightText: 2026 Krita Mobile Touch Studio Contributors
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

import QtQuick 2.15

Item {
    anchors.fill: parent

    Rectangle {
        anchors.fill: parent
        radius: 23
        color: pillArea.pressed ? "#EE3D8BFF" : "#CC18181D"
        border.width: 1
        border.color: "#44FFFFFF"

        Image {
            anchors.centerIn: parent
            width: 20; height: 20; sourceSize: Qt.size(40, 40)
            source: "image://touchstudio/icon/menu/F0F0F5"
        }

        MouseArea {
            id: pillArea
            anchors.fill: parent
            onClicked: touchStudio.hudVisible = true
        }
    }
}
