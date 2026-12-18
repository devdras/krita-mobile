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
        radius: 18
        color: "#F217171F"
        border.width: 1
        border.color: "#33FFFFFF"

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "Adjustments & Filters"
                    color: "#F4F4FA"
                    font.pixelSize: 15
                    font.bold: true
                    Layout.fillWidth: true
                }
                Rectangle {
                    Layout.preferredWidth: 36; Layout.preferredHeight: 36; radius: 9
                    color: closeArea.pressed ? "#33FFFFFF" : "#18FFFFFF"
                    Image {
                        anchors.centerIn: parent
                        width: 16; height: 16; sourceSize: Qt.size(32, 32)
                        source: "image://touchstudio/icon/close/C8C8D6"
                    }
                    MouseArea { id: closeArea; anchors.fill: parent; onClicked: touchStudio.closePopover() }
                }
            }

            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: width
                contentHeight: adjCol.implicitHeight
                clip: true

                ColumnLayout {
                    id: adjCol
                    width: parent.width
                    spacing: 6

                    Repeater {
                        model: [
                            { title: "Hue / Saturation / Lightness", action: "krita_filter_hsvadjustment" },
                            { title: "Color Balance", action: "krita_filter_colorbalance" },
                            { title: "Curves", action: "krita_filter_perchannel" },
                            { title: "Levels", action: "krita_filter_levels" },
                            { title: "Gradient Map", action: "krita_filter_gradientmap" },
                            { title: "Invert Colors", action: "krita_filter_invert" },
                            { title: "Gaussian Blur", action: "krita_filter_gaussian blur" },
                            { title: "Motion Blur", action: "krita_filter_motion blur" },
                            { title: "Lens Blur", action: "krita_filter_lens blur" },
                            { title: "Sharpen", action: "krita_filter_sharpen" },
                            { title: "Unsharp Mask", action: "krita_filter_unsharp" },
                            { title: "Random Noise", action: "krita_filter_noise" },
                            { title: "Halftone", action: "krita_filter_halftone" },
                            { title: "Filter Gallery...", action: "filter_gallery" }
                        ]

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 38
                            radius: 10
                            color: itemArea.pressed ? "#33FFFFFF" : "#15FFFFFF"

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.leftMargin: 12
                                text: modelData.title
                                color: "#EFEFF6"
                                font.pixelSize: 13
                                font.weight: Font.Medium
                            }

                            MouseArea {
                                id: itemArea
                                anchors.fill: parent
                                onClicked: touchStudio.triggerAction(modelData.action)
                            }
                        }
                    }
                }
            }
        }
    }
}
