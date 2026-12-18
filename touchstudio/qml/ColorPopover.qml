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

    readonly property color panelBg: "#F217171F"
    readonly property color panelBorder: "#33FFFFFF"
    readonly property color accent: "#3D8BFF"

    property string mode: "disc" // "disc" | "classic" | "palettes"
    property bool paletteEditMode: false
    property real hue: touchStudio.foregroundColor.hsvHue >= 0 ? touchStudio.foregroundColor.hsvHue : 0.0
    property real sat: touchStudio.foregroundColor.hsvSaturation
    property real val: touchStudio.foregroundColor.hsvValue

    function applyHsv() {
        touchStudio.foregroundColor = Qt.hsva(hue, sat, val, 1.0)
    }

    Connections {
        target: touchStudio
        function onForegroundColorChanged() {
            var c = touchStudio.foregroundColor
            if (c.hsvHue >= 0) root.hue = c.hsvHue
            root.sat = c.hsvSaturation
            root.val = c.hsvValue
        }
    }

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
                    text: "Color"
                    color: "#F4F4FA"
                    font.pixelSize: 16
                    font.bold: true
                }
                Rectangle {
                    Layout.preferredWidth: 24; Layout.preferredHeight: 24; radius: 12
                    color: touchStudio.foregroundColor
                    border.width: 2; border.color: "#EAEAF2"
                }
                Text {
                    text: touchStudio.foregroundColor.toString().toUpperCase()
                    color: "#9C9CB0"
                    font.pixelSize: 12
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

            // Disc | Classic | Palettes Mode Toggle (full-width segmented bar)
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 32
                radius: 9
                color: "#121218"
                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 2
                    spacing: 2
                    Rectangle {
                        Layout.fillWidth: true; Layout.fillHeight: true; radius: 7
                        color: root.mode === "disc" ? root.accent : "transparent"
                        Text { anchors.centerIn: parent; text: "Disc"; color: "#FFFFFF"; font.pixelSize: 11; font.bold: root.mode === "disc" }
                        MouseArea { anchors.fill: parent; onClicked: root.mode = "disc" }
                    }
                    Rectangle {
                        Layout.fillWidth: true; Layout.fillHeight: true; radius: 7
                        color: root.mode === "classic" ? root.accent : "transparent"
                        Text { anchors.centerIn: parent; text: "Classic"; color: "#FFFFFF"; font.pixelSize: 11; font.bold: root.mode === "classic" }
                        MouseArea { anchors.fill: parent; onClicked: root.mode = "classic" }
                    }
                    Rectangle {
                        Layout.fillWidth: true; Layout.fillHeight: true; radius: 7
                        color: root.mode === "palettes" ? root.accent : "transparent"
                        Text { anchors.centerIn: parent; text: "Palettes"; color: "#FFFFFF"; font.pixelSize: 11; font.bold: root.mode === "palettes" }
                        MouseArea { anchors.fill: parent; onClicked: root.mode = "palettes" }
                    }
                }
            }

            // PROCREATE-STYLE COLOR DISC MODE
            Item {
                id: discContainer
                visible: root.mode === "disc"
                Layout.fillWidth: true
                Layout.preferredHeight: 222

                Canvas {
                    id: hueRing
                    width: 214; height: 214
                    anchors.centerIn: parent
                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.reset()
                        var cx = width / 2
                        var cy = height / 2
                        var rOuter = width / 2 - 2
                        var rInner = rOuter - 24
                        for (var a = 0; a < 360; a += 2) {
                            var start = (a - 1) * Math.PI / 180
                            var end = (a + 2) * Math.PI / 180
                            ctx.beginPath()
                            ctx.arc(cx, cy, (rOuter + rInner) / 2, start, end)
                            ctx.strokeStyle = "hsl(" + a + ", 100%, 50%)"
                            ctx.lineWidth = rOuter - rInner
                            ctx.stroke()
                        }
                    }
                }

                // Hue Ring Indicator
                Rectangle {
                    property real rMid: 93
                    property real ang: root.hue * 2 * Math.PI
                    width: 20; height: 20; radius: 10
                    x: discContainer.width / 2 + Math.cos(ang) * rMid - width / 2
                    y: discContainer.height / 2 + Math.sin(ang) * rMid - height / 2
                    color: Qt.hsva(root.hue, 1.0, 1.0, 1.0)
                    border.width: 2.5; border.color: "#FFFFFF"
                }

                // Ring Touch Area
                MouseArea {
                    anchors.fill: hueRing
                    preventStealing: true
                    function updateRing(mx, my) {
                        var dx = mx - width / 2
                        var dy = my - height / 2
                        var a = Math.atan2(dy, dx)
                        if (a < 0) a += 2 * Math.PI
                        root.hue = a / (2 * Math.PI)
                        root.applyHsv()
                    }
                    onPressed: updateRing(mouse.x, mouse.y)
                    onPositionChanged: if (pressed) updateRing(mouse.x, mouse.y)
                    onReleased: touchStudio.commitRecentColor()
                }

                // Inner SV Square inside the Hue Ring
                Item {
                    id: innerSv
                    width: 110; height: 110
                    anchors.centerIn: parent

                    Rectangle { anchors.fill: parent; radius: 8; color: Qt.hsva(root.hue, 1.0, 1.0, 1.0) }
                    Rectangle {
                        anchors.fill: parent; radius: 8
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: "#FFFFFFFF" }
                            GradientStop { position: 1.0; color: "#00FFFFFF" }
                        }
                    }
                    Rectangle {
                        anchors.fill: parent; radius: 8
                        gradient: Gradient {
                            orientation: Gradient.Vertical
                            GradientStop { position: 0.0; color: "#00000000" }
                            GradientStop { position: 1.0; color: "#FF000000" }
                        }
                    }
                    Rectangle {
                        width: 18; height: 18; radius: 9
                        x: root.sat * innerSv.width - width / 2
                        y: (1.0 - root.val) * innerSv.height - height / 2
                        color: touchStudio.foregroundColor
                        border.width: 2; border.color: "#FFFFFF"
                    }
                    MouseArea {
                        anchors.fill: parent
                        preventStealing: true
                        function updateInnerSV(mx, my) {
                            root.sat = Math.max(0.0, Math.min(1.0, mx / width))
                            root.val = 1.0 - Math.max(0.0, Math.min(1.0, my / height))
                            root.applyHsv()
                        }
                        onPressed: updateInnerSV(mouse.x, mouse.y)
                        onPositionChanged: if (pressed) updateInnerSV(mouse.x, mouse.y)
                        onReleased: touchStudio.commitRecentColor()
                    }
                }
            }

            // CLASSIC SV BOX + HUE BAR MODE
            Item {
                id: svBox
                visible: root.mode === "classic"
                Layout.fillWidth: true
                Layout.preferredHeight: 184

                Rectangle { anchors.fill: parent; radius: 12; color: Qt.hsva(root.hue, 1.0, 1.0, 1.0) }
                Rectangle {
                    anchors.fill: parent; radius: 12
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "#FFFFFFFF" }
                        GradientStop { position: 1.0; color: "#00FFFFFF" }
                    }
                }
                Rectangle {
                    anchors.fill: parent; radius: 12
                    gradient: Gradient {
                        orientation: Gradient.Vertical
                        GradientStop { position: 0.0; color: "#00000000" }
                        GradientStop { position: 1.0; color: "#FF000000" }
                    }
                }
                Rectangle {
                    width: 20; height: 20; radius: 10
                    x: Math.max(0, Math.min(svBox.width - width, root.sat * svBox.width - width / 2))
                    y: Math.max(0, Math.min(svBox.height - height, (1.0 - root.val) * svBox.height - height / 2))
                    color: touchStudio.foregroundColor
                    border.width: 2.5; border.color: "#FFFFFF"
                }
                MouseArea {
                    anchors.fill: parent
                    preventStealing: true
                    function updateSV(mx, my) {
                        root.sat = Math.max(0.0, Math.min(1.0, mx / width))
                        root.val = 1.0 - Math.max(0.0, Math.min(1.0, my / height))
                        root.applyHsv()
                    }
                    onPressed: updateSV(mouse.x, mouse.y)
                    onPositionChanged: if (pressed) updateSV(mouse.x, mouse.y)
                    onReleased: touchStudio.commitRecentColor()
                }
            }

            Item {
                id: hueBar
                visible: root.mode === "classic"
                Layout.fillWidth: true
                height: 28

                Rectangle {
                    anchors.fill: parent; radius: 10
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.00; color: "#FF0000" }
                        GradientStop { position: 0.17; color: "#FFFF00" }
                        GradientStop { position: 0.33; color: "#00FF00" }
                        GradientStop { position: 0.50; color: "#00FFFF" }
                        GradientStop { position: 0.67; color: "#0000FF" }
                        GradientStop { position: 0.83; color: "#FF00FF" }
                        GradientStop { position: 1.00; color: "#FF0000" }
                    }
                }
                Rectangle {
                    width: 14; height: 32; radius: 7
                    anchors.verticalCenter: parent.verticalCenter
                    x: Math.max(0, Math.min(hueBar.width - width, root.hue * hueBar.width - width / 2))
                    color: Qt.hsva(root.hue, 1.0, 1.0, 1.0)
                    border.width: 2.5; border.color: "#FFFFFF"
                }
                MouseArea {
                    anchors.fill: parent
                    preventStealing: true
                    function updateHue(mx) {
                        root.hue = Math.max(0.0, Math.min(0.999, mx / width))
                        root.applyHsv()
                    }
                    onPressed: updateHue(mouse.x)
                    onPositionChanged: if (pressed) updateHue(mouse.x)
                    onReleased: touchStudio.commitRecentColor()
                }
            }

            // CUSTOM PALETTES TAB
            ColumnLayout {
                visible: root.mode === "palettes"
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 8

                // Palette Selector Strip + New/Del
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Flickable {
                        Layout.fillWidth: true
                        height: 32
                        contentWidth: palStrip.implicitWidth
                        clip: true
                        Row {
                            id: palStrip
                            spacing: 5
                            Repeater {
                                model: touchStudio.customPalettes
                                Rectangle {
                                    height: 30
                                    width: palNameTxt.implicitWidth + 18
                                    radius: 8
                                    color: index === touchStudio.activePaletteIndex ? root.accent : "#18FFFFFF"
                                    Text {
                                        id: palNameTxt
                                        anchors.centerIn: parent
                                        text: modelData.name
                                        color: "#FFFFFF"
                                        font.pixelSize: 11
                                        font.bold: index === touchStudio.activePaletteIndex
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        onClicked: touchStudio.activePaletteIndex = index
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        width: 48; height: 30; radius: 8
                        color: newPalArea.pressed ? "#2B74E0" : root.accent
                        Text { anchors.centerIn: parent; text: "+ New"; color: "#FFFFFF"; font.pixelSize: 10; font.bold: true }
                        MouseArea { id: newPalArea; anchors.fill: parent; onClicked: touchStudio.createCustomPalette("") }
                    }

                    Rectangle {
                        visible: touchStudio.customPalettes.length > 1
                        width: 34; height: 30; radius: 8
                        color: delPalArea.pressed ? "#44FF6B6B" : "#18FFFFFF"
                        Text { anchors.centerIn: parent; text: "Del"; color: "#FF6B6B"; font.pixelSize: 10; font.bold: true }
                        MouseArea { id: delPalArea; anchors.fill: parent; onClicked: touchStudio.deleteActiveCustomPalette() }
                    }
                }

                // Add Current Color + Edit/Remove Toggle
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Rectangle {
                        Layout.fillWidth: true
                        height: 34
                        radius: 9
                        color: addColArea.pressed ? "#38FFFFFF" : "#1CFFFFFF"
                        border.width: 1; border.color: "#28FFFFFF"
                        Text { anchors.centerIn: parent; text: "+ Add Current Color"; color: "#F2F2FA"; font.pixelSize: 12; font.weight: Font.Medium }
                        MouseArea { id: addColArea; anchors.fill: parent; onClicked: touchStudio.addCurrentColorToPalette() }
                    }

                    Rectangle {
                        width: 68; height: 34; radius: 9
                        color: root.paletteEditMode ? "#44FF6B6B" : "#18FFFFFF"
                        border.width: root.paletteEditMode ? 1 : 0; border.color: "#FF6B6B"
                        Text { anchors.centerIn: parent; text: root.paletteEditMode ? "Done" : "Remove"; color: root.paletteEditMode ? "#FFFFFF" : "#C8C8D8"; font.pixelSize: 11 }
                        MouseArea { anchors.fill: parent; onClicked: root.paletteEditMode = !root.paletteEditMode }
                    }
                }

                // Active Custom Palette Swatch Grid
                Flickable {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentHeight: customSwatchGrid.implicitHeight
                    clip: true

                    Grid {
                        id: customSwatchGrid
                        width: parent.width
                        columns: 6
                        spacing: 7
                        readonly property int cellSz: Math.max(36, Math.floor((width - 5 * spacing) / 6))

                        Repeater {
                            model: (touchStudio.activePaletteIndex >= 0 && touchStudio.activePaletteIndex < touchStudio.customPalettes.length)
                                   ? touchStudio.customPalettes[touchStudio.activePaletteIndex].colors
                                   : []
                            Rectangle {
                                width: customSwatchGrid.cellSz
                                height: customSwatchGrid.cellSz
                                radius: 9
                                color: modelData
                                border.width: Qt.colorEqual(modelData, touchStudio.foregroundColor) ? 2.5 : 1
                                border.color: Qt.colorEqual(modelData, touchStudio.foregroundColor) ? "#FFFFFF" : "#38FFFFFF"

                                Rectangle {
                                    visible: root.paletteEditMode
                                    anchors.top: parent.top; anchors.right: parent.right
                                    width: 16; height: 16; radius: 8
                                    color: "#EEFF4D4F"
                                    Text { anchors.centerIn: parent; text: "×"; color: "#FFFFFF"; font.pixelSize: 11; font.bold: true }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        if (root.paletteEditMode) {
                                            touchStudio.removeColorFromPalette(index)
                                        } else {
                                            touchStudio.foregroundColor = modelData
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Recent / Starter Swatches (shown in Disc & Classic modes)
            Text { visible: root.mode !== "palettes"; text: "RECENT"; color: "#7E7E94"; font.pixelSize: 10; font.bold: true }

            Grid {
                id: swatchGrid
                visible: root.mode !== "palettes"
                Layout.fillWidth: true
                columns: 8
                spacing: 6
                readonly property int swatchSize: Math.max(26, Math.floor((width - 7 * spacing) / 8))

                Repeater {
                    model: touchStudio.recentColors
                    Rectangle {
                        width: swatchGrid.swatchSize; height: swatchGrid.swatchSize; radius: 8
                        color: modelData
                        border.width: Qt.colorEqual(modelData, touchStudio.foregroundColor) ? 2.5 : 1
                        border.color: Qt.colorEqual(modelData, touchStudio.foregroundColor) ? "#FFFFFF" : "#33FFFFFF"
                        MouseArea {
                            anchors.fill: parent
                            onClicked: touchStudio.foregroundColor = modelData
                        }
                    }
                }
            }
        }
    }
}
