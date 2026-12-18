/*
 * SPDX-FileCopyrightText: 2026 Krita Mobile Touch Studio Contributors
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

import QtQuick 2.15
import QtQuick.Layouts 1.15

Rectangle {
    id: root
    anchors.fill: parent
    color: "#111116"

    readonly property color cardBg: "#1A1A23"
    readonly property color cardBorder: "#2A2A38"
    readonly property color accent: "#3D8BFF"

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 28
        spacing: 24

        // Top Header Bar
        RowLayout {
            Layout.fillWidth: true
            spacing: 14

            // Universal Main Menu Button (same menu as Canvas & Desktop)
            Rectangle {
                height: 44
                width: 96
                radius: 13
                color: menuArea.pressed ? "#2E2E3E" : (touchStudio.wrenchOpen ? root.accent : root.cardBg)
                border.width: 1
                border.color: root.cardBorder

                RowLayout {
                    anchors.centerIn: parent
                    spacing: 6
                    Image {
                        Layout.preferredWidth: 18
                        Layout.preferredHeight: 18
                        sourceSize: Qt.size(36, 36)
                        source: "image://touchstudio/icon/menu/FFFFFF"
                    }
                    Text {
                        text: "Menu"
                        color: "#FFFFFF"
                        font.pixelSize: 13
                        font.bold: true
                    }
                }
                MouseArea {
                    id: menuArea
                    anchors.fill: parent
                    onClicked: touchStudio.wrenchOpen = !touchStudio.wrenchOpen
                }
            }

            ColumnLayout {
                spacing: 2
                Text {
                    text: "Gallery"
                    color: "#F4F4F9"
                    font.pixelSize: 28
                    font.bold: true
                }
                Text {
                    text: "Krita Touch Studio"
                    color: "#8E8EA2"
                    font.pixelSize: 13
                }
            }

            Item { Layout.fillWidth: true }

            // Segmented Mode Toggle: Tablet | Desktop
            Rectangle {
                height: 44
                width: modeRow.implicitWidth + 8
                radius: 13
                color: "#1B1B24"
                border.width: 1
                border.color: root.cardBorder

                RowLayout {
                    id: modeRow
                    anchors.centerIn: parent
                    spacing: 4

                    Rectangle {
                        implicitWidth: 112
                        implicitHeight: 36
                        radius: 10
                        color: touchStudio.touchStudioEnabled ? root.accent : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: "Tablet Mode"
                            color: touchStudio.touchStudioEnabled ? "#FFFFFF" : "#9E9EB0"
                            font.pixelSize: 13
                            font.bold: touchStudio.touchStudioEnabled
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: touchStudio.touchStudioEnabled = true
                        }
                    }

                    Rectangle {
                        implicitWidth: 96
                        implicitHeight: 36
                        radius: 10
                        color: !touchStudio.touchStudioEnabled ? root.accent : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: "Desktop"
                            color: !touchStudio.touchStudioEnabled ? "#FFFFFF" : "#9E9EB0"
                            font.pixelSize: 13
                            font.bold: !touchStudio.touchStudioEnabled
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: touchStudio.touchStudioEnabled = false
                        }
                    }
                }
            }

            // Open File Button
            Rectangle {
                height: 44
                width: 108
                radius: 13
                color: openArea.pressed ? "#2E2E3E" : root.cardBg
                border.width: 1
                border.color: root.cardBorder

                Text {
                    anchors.centerIn: parent
                    text: "Open..."
                    color: "#EAEAF2"
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                }
                MouseArea {
                    id: openArea
                    anchors.fill: parent
                    onClicked: touchStudio.openFileDialog()
                }
            }

            // Primary + New Canvas Button
            Rectangle {
                height: 44
                width: 150
                radius: 13
                color: newArea.pressed ? "#2B74E0" : root.accent

                Text {
                    anchors.centerIn: parent
                    text: "+ New Canvas"
                    color: "#FFFFFF"
                    font.pixelSize: 14
                    font.bold: true
                }
                MouseArea {
                    id: newArea
                    anchors.fill: parent
                    onClicked: touchStudio.createScreenSizeCanvas()
                }
            }
        }

        // Quick Canvas Presets Strip
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 10

            Text {
                text: "QUICK START CANVAS"
                color: "#7E7E94"
                font.pixelSize: 11
                font.bold: true
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Repeater {
                    model: [
                        { title: "Screen Size", sub: "Native tablet resolution", action: "screen" },
                        { title: "Square", sub: "2048 × 2048 • 300 DPI", w: 2048, h: 2048, dpi: 300 },
                        { title: "4K Landscape", sub: "3840 × 2160 • 300 DPI", w: 3840, h: 2160, dpi: 300 },
                        { title: "A4 Print", sub: "2480 × 3508 • 300 DPI", w: 2480, h: 3508, dpi: 300 },
                        { title: "Custom...", sub: "Full Krita canvas setup", action: "custom" }
                    ]

                    Rectangle {
                        Layout.fillWidth: true
                        height: 82
                        radius: 15
                        color: presetArea.pressed ? "#262634" : root.cardBg
                        border.width: 1
                        border.color: presetArea.pressed ? root.accent : root.cardBorder

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 14
                            spacing: 4

                            Text {
                                text: modelData.title
                                color: "#F2F2F8"
                                font.pixelSize: 15
                                font.bold: true
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                            Text {
                                text: modelData.sub
                                color: "#8E8EA2"
                                font.pixelSize: 12
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }

                        MouseArea {
                            id: presetArea
                            anchors.fill: parent
                            onClicked: {
                                if (modelData.action === "screen") {
                                    touchStudio.createScreenSizeCanvas()
                                } else if (modelData.action === "custom") {
                                    touchStudio.openNewFileDialog()
                                } else {
                                    touchStudio.createQuickCanvas(modelData.w, modelData.h, modelData.dpi, modelData.title)
                                }
                            }
                        }
                    }
                }
            }
        }

        // Recent Artworks Grid
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 10

            Text {
                text: "RECENT ARTWORKS"
                color: "#7E7E94"
                font.pixelSize: 11
                font.bold: true
            }

            // Empty State
            Rectangle {
                visible: touchStudio.recentDocuments.length === 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 18
                color: "#15151D"
                border.width: 1
                border.color: "#242432"

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 10

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "No recent artworks yet"
                        color: "#D8D8E6"
                        font.pixelSize: 18
                        font.bold: true
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "Tap + New Canvas or any preset above to start sketching."
                        color: "#8A8A9E"
                        font.pixelSize: 13
                    }
                }
            }

            // Recent Grid
            GridView {
                visible: touchStudio.recentDocuments.length > 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                cellWidth: Math.max(200, width / Math.max(2, Math.floor(width / 220)))
                cellHeight: 156
                model: touchStudio.recentDocuments

                delegate: Item {
                    width: GridView.view.cellWidth
                    height: GridView.view.cellHeight

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 7
                        radius: 15
                        color: docArea.pressed ? "#272736" : root.cardBg
                        border.width: 1
                        border.color: docArea.pressed ? root.accent : root.cardBorder

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 14
                            spacing: 8

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 10
                                color: "#121218"
                                border.width: 1
                                border.color: "#232330"
                                clip: true

                                Text {
                                    anchors.centerIn: parent
                                    visible: thumbImg.status !== Image.Ready || thumbImg.implicitWidth <= 4
                                    text: modelData.ext || "KRA"
                                    color: "#4E5670"
                                    font.pixelSize: 22
                                    font.bold: true
                                }

                                Image {
                                    id: thumbImg
                                    anchors.fill: parent
                                    anchors.margins: 2
                                    fillMode: Image.PreserveAspectCrop
                                    smooth: true
                                    asynchronous: true
                                    source: "image://touchstudio/doc/" + index + "?v=" + touchStudio.docVersion
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: modelData.title
                                color: "#EFEFF6"
                                font.pixelSize: 13
                                font.weight: Font.Medium
                                elide: Text.ElideMiddle
                            }
                        }

                        MouseArea {
                            id: docArea
                            anchors.fill: parent
                            onClicked: touchStudio.openRecentDocument(modelData.path)
                        }
                    }
                }
            }
        }
    }
}
