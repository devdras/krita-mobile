/*
 * SPDX-FileCopyrightText: 2026 Krita Mobile Touch Studio Contributors
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

import QtQuick 2.15

Item {
    id: root
    anchors.fill: parent

    readonly property var slots: [
        { label: "Clear Layer", act: "clear" },
        { label: "Flip H",      act: "flip" },
        { label: "Copy",        act: "copy" },
        { label: "Paste",       act: "paste" },
        { label: "Reset View",  act: "reset" },
        { label: "Hide HUD",    act: "hide" }
    ]

    // Center Close Button
    Rectangle {
        anchors.centerIn: parent
        width: 56; height: 56; radius: 28
        color: centerArea.pressed ? "#3D8BFF" : "#EE181822"
        border.width: 2; border.color: "#44FFFFFF"

        Image {
            anchors.centerIn: parent
            width: 18; height: 18; sourceSize: Qt.size(36, 36)
            source: "image://touchstudio/icon/close/FFFFFF"
        }
        MouseArea {
            id: centerArea
            anchors.fill: parent
            onClicked: touchStudio.closePopover()
        }
    }

    // 6 Radial Action Pills
    Repeater {
        model: root.slots
        delegate: Rectangle {
            property real angle: (index * 60 - 90) * Math.PI / 180.0
            property real radiusDist: 92

            width: 82; height: 40; radius: 13
            x: root.width / 2 + Math.cos(angle) * radiusDist - width / 2
            y: root.height / 2 + Math.sin(angle) * radiusDist - height / 2
            color: slotArea.pressed ? "#EE3D8BFF" : "#EC181822"
            border.width: 1; border.color: "#38FFFFFF"

            Text {
                anchors.centerIn: parent
                text: modelData.label
                color: "#F4F4FA"
                font.pixelSize: 11
                font.bold: true
            }

            MouseArea {
                id: slotArea
                anchors.fill: parent
                onClicked: {
                    if (modelData.act === "clear") touchStudio.triggerClearLayer()
                    else if (modelData.act === "flip") touchStudio.triggerFlipCanvas()
                    else if (modelData.act === "copy") touchStudio.triggerAction("edit_copy")
                    else if (modelData.act === "paste") touchStudio.triggerAction("edit_paste")
                    else if (modelData.act === "reset") touchStudio.triggerResetView()
                    else if (modelData.act === "hide") touchStudio.hudVisible = false
                }
            }
        }
    }
}
