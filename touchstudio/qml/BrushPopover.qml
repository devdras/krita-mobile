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

    readonly property bool compact: root.width < 390
    readonly property color panelBg: "#F217171F"
    readonly property color panelBorder: "#33FFFFFF"
    readonly property color accent: "#3D8BFF"

    Rectangle {
        anchors.fill: parent
        radius: 18
        color: root.panelBg
        border.width: 1
        border.color: root.panelBorder

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 10

            // Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: "Brushes"
                    color: "#F4F4FA"
                    font.pixelSize: 16
                    font.bold: true
                }
                Text {
                    text: touchStudio.currentPresetName
                    color: "#8E8EA4"
                    font.pixelSize: 12
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Rectangle {
                    Layout.preferredWidth: 56; Layout.preferredHeight: 32; radius: 8
                    color: editArea.pressed ? "#38FFFFFF" : "#1EFFFFFF"
                    Text { anchors.centerIn: parent; text: "Edit..."; color: "#E6E6F4"; font.pixelSize: 11; font.weight: Font.Medium }
                    MouseArea { id: editArea; anchors.fill: parent; onClicked: touchStudio.openBrushEditor() }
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

            // Search Box
            Rectangle {
                Layout.fillWidth: true
                height: 36
                radius: 10
                color: "#14FFFFFF"
                border.width: 1
                border.color: searchInput.activeFocus ? root.accent : "#22FFFFFF"

                TextInput {
                    id: searchInput
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    verticalAlignment: TextInput.AlignVCenter
                    color: "#F2F2F8"
                    font.pixelSize: 13
                    text: touchStudio.brushSearchQuery
                    onTextChanged: touchStudio.brushSearchQuery = text

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: searchInput.text.length === 0
                        text: "Search brushes..."
                        color: "#76768A"
                        font.pixelSize: 13
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    propagateComposedEvents: true
                    onPressed: {
                        searchInput.forceActiveFocus()
                        mouse.accepted = false
                    }
                }
            }

            // Phone Compact Horizontal Category Strip (< 390dp)
            ListView {
                visible: root.compact
                Layout.fillWidth: true
                Layout.preferredHeight: 32
                orientation: ListView.Horizontal
                clip: true
                spacing: 5
                model: touchStudio.brushTags

                delegate: Rectangle {
                    height: 30
                    width: hTagLbl.implicitWidth + 18
                    radius: 8
                    color: modelData === touchStudio.selectedBrushTag ? root.accent : "#18FFFFFF"
                    Text {
                        id: hTagLbl
                        anchors.centerIn: parent
                        text: modelData
                        color: modelData === touchStudio.selectedBrushTag ? "#FFFFFF" : "#C8C8D8"
                        font.pixelSize: 11
                        font.weight: modelData === touchStudio.selectedBrushTag ? Font.DemiBold : Font.Normal
                    }
                    MouseArea { anchors.fill: parent; onClicked: touchStudio.selectedBrushTag = modelData }
                }
            }

            // Two-Column Body on Tablets (Tags left + Grid right), Full-Width Grid on Phones
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 10

                // Left: Tag Categories (tablets only)
                ListView {
                    visible: !root.compact
                    Layout.preferredWidth: 118
                    Layout.fillHeight: true
                    clip: true
                    spacing: 4
                    model: touchStudio.brushTags

                    delegate: Rectangle {
                        width: ListView.view.width
                        height: 36
                        radius: 9
                        color: modelData === touchStudio.selectedBrushTag ? root.accent : "#12FFFFFF"

                        Text {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 8
                            verticalAlignment: Text.AlignVCenter
                            text: modelData
                            color: modelData === touchStudio.selectedBrushTag ? "#FFFFFF" : "#C8C8D8"
                            font.pixelSize: 12
                            font.weight: modelData === touchStudio.selectedBrushTag ? Font.DemiBold : Font.Normal
                            elide: Text.ElideRight
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: touchStudio.selectedBrushTag = modelData
                        }
                    }
                }

                // Right: Desktop-style Visual Brush Preset Thumbnail Grid
                GridView {
                    id: presetGrid
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    cellWidth: Math.max(92, width / Math.max(2, Math.floor(width / 98)))
                    cellHeight: 114
                    model: touchStudio.brushPresets

                    delegate: Item {
                        width: GridView.view.cellWidth
                        height: GridView.view.cellHeight

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 4
                            radius: 11
                            color: modelData.active ? "#333D8BFF" : "#18FFFFFF"
                            border.width: modelData.active ? 2 : 1
                            border.color: modelData.active ? root.accent : "#22FFFFFF"

                            MouseArea {
                                anchors.fill: parent
                                onClicked: touchStudio.selectBrushPreset(index)
                            }

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 6
                                spacing: 4

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: 7
                                    color: "#22222C"
                                    clip: true

                                    Image {
                                        anchors.fill: parent
                                        anchors.margins: 2
                                        fillMode: Image.PreserveAspectFit
                                        smooth: true
                                        asynchronous: false
                                        sourceSize: Qt.size(96, 96)
                                        source: "image://touchstudio/preset/" + modelData.row + "?v=" + touchStudio.brushVersion
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.name
                                    color: "#EFEFF8"
                                    font.pixelSize: 10
                                    font.weight: modelData.active ? Font.DemiBold : Font.Normal
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                }
                            }

                            // Favorite Star Toggle Button (above card MouseArea so taps always hit star!)
                            Rectangle {
                                z: 5
                                anchors.top: parent.top
                                anchors.right: parent.right
                                anchors.margins: 8
                                width: 28; height: 28; radius: 8
                                color: modelData.favorite ? "#DD17171F" : "#9917171F"

                                Image {
                                    anchors.centerIn: parent
                                    width: 15; height: 15; sourceSize: Qt.size(30, 30)
                                    source: "image://touchstudio/icon/"
                                            + (modelData.favorite ? "star-filled/FFD54F" : "star/B0B0C4")
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    anchors.margins: -4
                                    onClicked: touchStudio.toggleFavoriteBrush(modelData.name)
                                }
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        width: parent.width - 24
                        visible: touchStudio.brushPresets.length === 0
                        text: touchStudio.selectedBrushTag === "Favorites"
                              ? "No favorite brushes yet.\nTap the star on any brush to add it here."
                              : "No matching brushes."
                        color: "#7E7E94"
                        font.pixelSize: 12
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                    }
                }
            }

            // Subtle divider above footer so scrolled cards never hard-clip mid-label
            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: "#22FFFFFF"
            }

            // Brush Smoothing / Stabilizer Strip
            RowLayout {
                Layout.fillWidth: true
                spacing: 4

                Text { text: "Smooth"; color: "#9898AC"; font.pixelSize: 11 }
                Repeater {
                    model: [
                        { id: "none", label: "Off" },
                        { id: "basic", label: "Basic" },
                        { id: "weighted", label: "Weighted" },
                        { id: "stabilizer", label: "Stabilizer" }
                    ]
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 28
                        radius: 7
                        color: touchStudio.brushSmoothing === modelData.id ? root.accent : "#18FFFFFF"
                        Text {
                            anchors.centerIn: parent
                            text: modelData.label
                            color: "#F2F2F8"
                            font.pixelSize: 10
                            font.bold: touchStudio.brushSmoothing === modelData.id
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: touchStudio.brushSmoothing = modelData.id
                        }
                    }
                }
            }

            // Quick-Tweak Footer: Flow
            Rectangle {
                Layout.fillWidth: true
                height: 36
                radius: 10
                color: "#12FFFFFF"

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8

                    Text { text: "Flow"; color: "#A8A8BC"; font.pixelSize: 12 }
                    Item {
                        Layout.fillWidth: true
                        height: 24
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width; height: 6; radius: 3; color: "#28FFFFFF"
                            Rectangle {
                                width: parent.width * touchStudio.brushFlow
                                height: parent.height; radius: 3; color: root.accent
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            preventStealing: true
                            function setFlowX(mx) {
                                touchStudio.brushFlow = Math.max(0.01, Math.min(1.0, mx / width))
                            }
                            onPressed: setFlowX(mouse.x)
                            onPositionChanged: if (pressed) setFlowX(mouse.x)
                        }
                    }
                    Text {
                        text: Math.round(touchStudio.brushFlow * 100) + "%"
                        color: "#EFEFF6"
                        font.pixelSize: 12
                        width: 36
                        horizontalAlignment: Text.AlignRight
                    }
                }
            }
        }
    }
}
