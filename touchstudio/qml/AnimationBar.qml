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

    component AnimBtn: Rectangle {
        id: b
        property string label: ""
        property bool active: false
        property bool primary: false
        signal clicked()

        implicitWidth: Math.max(40, lbl.implicitWidth + 16)
        implicitHeight: 38
        radius: 10
        color: bArea.pressed ? "#44FFFFFF"
               : (primary ? root.accent : (active ? "#333D8BFF" : "#18FFFFFF"))
        border.width: active ? 1 : 0
        border.color: root.accent

        Text {
            id: lbl
            anchors.centerIn: parent
            text: b.label
            color: "#FFFFFF"
            font.pixelSize: 12
            font.bold: b.primary || b.active
        }

        MouseArea {
            id: bArea
            anchors.fill: parent
            onClicked: b.clicked()
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: 16
        color: "#F217171F"
        border.width: 1
        border.color: "#33FFFFFF"

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 8

            Rectangle {
                width: 42; height: 38; radius: 10
                color: playArea.pressed ? "#2B74E0" : root.accent
                Image {
                    anchors.centerIn: parent
                    width: 18; height: 18; sourceSize: Qt.size(36, 36)
                    source: "image://touchstudio/icon/" + (touchStudio.animPlaying ? "pause" : "play") + "/FFFFFF"
                }
                MouseArea { id: playArea; anchors.fill: parent; onClicked: touchStudio.toggleAnimationPlayback() }
            }

            Rectangle {
                width: 36; height: 38; radius: 10
                color: prevArea.pressed ? "#44FFFFFF" : "#18FFFFFF"
                Image {
                    anchors.centerIn: parent
                    width: 18; height: 18; sourceSize: Qt.size(36, 36)
                    source: "image://touchstudio/icon/prev/FFFFFF"
                }
                MouseArea { id: prevArea; anchors.fill: parent; onClicked: touchStudio.animPrevFrame() }
            }

            Rectangle {
                width: 36; height: 38; radius: 10
                color: nextArea.pressed ? "#44FFFFFF" : "#18FFFFFF"
                Image {
                    anchors.centerIn: parent
                    width: 18; height: 18; sourceSize: Qt.size(36, 36)
                    source: "image://touchstudio/icon/next/FFFFFF"
                }
                MouseArea { id: nextArea; anchors.fill: parent; onClicked: touchStudio.animNextFrame() }
            }

            // Scrollable Frame Strip (0..47) with keyframe dots & auto-scroll
            ListView {
                id: frameStrip
                Layout.fillWidth: true
                height: 40
                orientation: ListView.Horizontal
                clip: true
                spacing: 4
                model: 48

                Connections {
                    target: touchStudio
                    function onAnimationStateChanged() {
                        if (touchStudio.animCurrentFrame >= 0 && touchStudio.animCurrentFrame < 48) {
                            frameStrip.positionViewAtIndex(touchStudio.animCurrentFrame, ListView.Contain)
                        }
                    }
                }

                delegate: Rectangle {
                    property bool hasKeyframe: touchStudio.animKeyframes.indexOf(index) !== -1
                    width: 36
                    height: 38
                    radius: 8
                    color: index === touchStudio.animCurrentFrame
                           ? root.accent
                           : (hasKeyframe ? "#303D8BFF" : "#18FFFFFF")
                    border.width: 1
                    border.color: index === touchStudio.animCurrentFrame
                                  ? "#FFFFFF"
                                  : (hasKeyframe ? root.accent : "#18FFFFFF")

                    Text {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: hasKeyframe ? -3 : 0
                        text: index
                        color: index === touchStudio.animCurrentFrame ? "#FFFFFF" : "#C0C0D2"
                        font.pixelSize: 11
                        font.bold: index === touchStudio.animCurrentFrame || hasKeyframe
                    }

                    Rectangle {
                        visible: hasKeyframe
                        width: 5; height: 5; radius: 2.5
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 4
                        color: index === touchStudio.animCurrentFrame ? "#FFFFFF" : root.accent
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: touchStudio.animGoToFrame(index)
                    }
                }
            }

            AnimBtn { label: "+ Frame"; onClicked: touchStudio.animAddBlankFrame() }
            AnimBtn { label: "Dup"; onClicked: touchStudio.animDuplicateFrame() }
            AnimBtn { label: "Del"; onClicked: touchStudio.animDeleteFrame() }
            AnimBtn {
                label: "Onion"
                active: touchStudio.animOnionSkin
                onClicked: touchStudio.animToggleOnionSkin()
            }

            // FPS Selector Pill (generous touch buttons)
            Rectangle {
                height: 38
                width: fpsRow.implicitWidth + 8
                radius: 10
                color: "#18FFFFFF"

                RowLayout {
                    id: fpsRow
                    anchors.centerIn: parent
                    spacing: 2

                    Rectangle {
                        width: 28; height: 34; radius: 7
                        color: decArea.pressed ? "#33FFFFFF" : "transparent"
                        Text { anchors.centerIn: parent; text: "−"; color: "#E0E0EE"; font.pixelSize: 16; font.bold: true }
                        MouseArea { id: decArea; anchors.fill: parent; onClicked: touchStudio.animFps = Math.max(1, touchStudio.animFps - 2) }
                    }
                    Text {
                        text: touchStudio.animFps + " fps"
                        color: "#FFFFFF"
                        font.pixelSize: 11
                        font.bold: true
                    }
                    Rectangle {
                        width: 28; height: 34; radius: 7
                        color: incArea.pressed ? "#33FFFFFF" : "transparent"
                        Text { anchors.centerIn: parent; text: "+"; color: "#E0E0EE"; font.pixelSize: 16; font.bold: true }
                        MouseArea { id: incArea; anchors.fill: parent; onClicked: touchStudio.animFps = Math.min(60, touchStudio.animFps + 2) }
                    }
                }
            }

            AnimBtn { label: "Export"; onClicked: touchStudio.animExportVideo() }

            Rectangle {
                width: 36; height: 36; radius: 9
                color: closeAnimArea.pressed ? "#33FFFFFF" : "#18FFFFFF"
                Image {
                    anchors.centerIn: parent
                    width: 16; height: 16; sourceSize: Qt.size(32, 32)
                    source: "image://touchstudio/icon/close/B8B8C8"
                }
                MouseArea {
                    id: closeAnimArea
                    anchors.fill: parent
                    onClicked: touchStudio.animationAssistVisible = false
                }
            }
        }
    }
}
