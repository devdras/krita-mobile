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

    readonly property bool compact: root.width < 680
    readonly property color cardBg: "#1A1A23"
    readonly property color cardBorder: "#2A2A38"
    readonly property color accent: "#3D8BFF"

    property bool customModalOpen: false
    property int customW: 2048
    property int customH: 2048
    property int customDpi: 300
    property string customBg: "white" // "white" | "dark" | "transparent"

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: root.compact ? 14 : 28
        spacing: root.compact ? 14 : 24

        // Top Header Bar (Row 1 on phones, full single row on tablets)
        RowLayout {
            Layout.fillWidth: true
            spacing: root.compact ? 8 : 14

            // Universal Main Menu Button (same menu as Canvas & Desktop)
            Rectangle {
                Layout.preferredHeight: root.compact ? 40 : 44
                Layout.preferredWidth: root.compact ? 44 : 96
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
                        visible: !root.compact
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
                spacing: 1
                Text {
                    text: "Gallery"
                    color: "#F4F4F9"
                    font.pixelSize: root.compact ? 22 : 28
                    font.bold: true
                }
                Text {
                    text: "Krita Touch"
                    color: "#8E8EA2"
                    font.pixelSize: root.compact ? 11 : 13
                }
            }

            Item { Layout.fillWidth: true }

            // Segmented Mode Toggle: Tablet | Desktop (inline on wide tablets)
            Rectangle {
                visible: !root.compact
                Layout.preferredHeight: 44
                Layout.preferredWidth: modeRow.implicitWidth + 8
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

            // Open File Button (inline on wide tablets)
            Rectangle {
                visible: !root.compact
                Layout.preferredHeight: 44
                Layout.preferredWidth: 108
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
                Layout.preferredHeight: root.compact ? 40 : 44
                Layout.preferredWidth: root.compact ? 112 : 150
                radius: 13
                color: newArea.pressed ? "#2B74E0" : root.accent

                Text {
                    anchors.centerIn: parent
                    text: root.compact ? "+ New" : "+ New Canvas"
                    color: "#FFFFFF"
                    font.pixelSize: root.compact ? 13 : 14
                    font.bold: true
                }
                MouseArea {
                    id: newArea
                    anchors.fill: parent
                    onClicked: touchStudio.createScreenSizeCanvas()
                }
            }
        }

        // Compact Row 2 on Phones: Mode Toggle + Open...
        RowLayout {
            visible: root.compact
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 38
                radius: 11
                color: "#1B1B24"
                border.width: 1
                border.color: root.cardBorder

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 3
                    spacing: 3
                    Rectangle {
                        Layout.fillWidth: true; Layout.fillHeight: true; radius: 8
                        color: touchStudio.touchStudioEnabled ? root.accent : "transparent"
                        Text { anchors.centerIn: parent; text: "Mobile UI"; color: touchStudio.touchStudioEnabled ? "#FFFFFF" : "#9E9EB0"; font.pixelSize: 12; font.bold: touchStudio.touchStudioEnabled }
                        MouseArea { anchors.fill: parent; onClicked: touchStudio.touchStudioEnabled = true }
                    }
                    Rectangle {
                        Layout.fillWidth: true; Layout.fillHeight: true; radius: 8
                        color: !touchStudio.touchStudioEnabled ? root.accent : "transparent"
                        Text { anchors.centerIn: parent; text: "Desktop"; color: !touchStudio.touchStudioEnabled ? "#FFFFFF" : "#9E9EB0"; font.pixelSize: 12; font.bold: !touchStudio.touchStudioEnabled }
                        MouseArea { anchors.fill: parent; onClicked: touchStudio.touchStudioEnabled = false }
                    }
                }
            }

            Rectangle {
                Layout.preferredWidth: 88
                Layout.preferredHeight: 38
                radius: 11
                color: openCompactArea.pressed ? "#2E2E3E" : root.cardBg
                border.width: 1
                border.color: root.cardBorder
                Text { anchors.centerIn: parent; text: "Open..."; color: "#EAEAF2"; font.pixelSize: 12; font.weight: Font.DemiBold }
                MouseArea { id: openCompactArea; anchors.fill: parent; onClicked: touchStudio.openFileDialog() }
            }
        }

        // Non-blocking Autosave Recovery Banner (replaces old desktop startup popup)
        Rectangle {
            visible: touchStudio.recoverableAutosaves.length > 0
            Layout.fillWidth: true
            Layout.preferredHeight: 54
            radius: 14
            color: "#243D8BFF"
            border.width: 1
            border.color: root.accent

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 12
                spacing: 10

                Text {
                    text: "Unsaved artwork (" + touchStudio.recoverableAutosaves.length + ")"
                    color: "#F2F2F8"
                    font.pixelSize: root.compact ? 12 : 13
                    font.bold: true
                    Layout.fillWidth: root.compact
                    elide: Text.ElideRight
                }
                Text {
                    visible: !root.compact
                    text: touchStudio.recoverableAutosaves.length > 0
                          ? (touchStudio.recoverableAutosaves[0].modified || "")
                          : ""
                    color: "#A8B8D8"
                    font.pixelSize: 12
                    Layout.fillWidth: true
                }
                Rectangle {
                    Layout.preferredWidth: 88; Layout.preferredHeight: 34; radius: 9
                    color: recArea.pressed ? "#2B74E0" : root.accent
                    Text { anchors.centerIn: parent; text: "Recover"; color: "#FFFFFF"; font.pixelSize: 12; font.bold: true }
                    MouseArea { id: recArea; anchors.fill: parent; onClicked: touchStudio.recoverAutosave(0) }
                }
                Rectangle {
                    Layout.preferredWidth: 78; Layout.preferredHeight: 34; radius: 9
                    color: discArea.pressed ? "#38FFFFFF" : "#1EFFFFFF"
                    Text { anchors.centerIn: parent; text: "Discard"; color: "#D6D6E4"; font.pixelSize: 12 }
                    MouseArea { id: discArea; anchors.fill: parent; onClicked: touchStudio.discardAllAutosaves() }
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

            // Single stationary MouseArea over presetViewport: butter-smooth 1:1 horizontal
            // swipe on phones (never shifts under finger, zero competing per-card MouseAreas!)
            Item {
                id: presetViewport
                Layout.fillWidth: true
                Layout.preferredHeight: root.compact ? 76 : 84
                clip: true

                readonly property var presetItems: [
                    { title: "Screen Size", sub: "Native screen", action: "screen" },
                    { title: "Square", sub: "2048 × 2048 • 300 DPI", w: 2048, h: 2048, dpi: 300 },
                    { title: "4K Landscape", sub: "3840 × 2160 • 300 DPI", w: 3840, h: 2160, dpi: 300 },
                    { title: "A4 Print", sub: "2480 × 3508 • 300 DPI", w: 2480, h: 3508, dpi: 300 },
                    { title: "Custom...", sub: "Width / Height / BG", action: "custom" }
                ]
                readonly property real cardSpacing: root.compact ? 10 : 12
                readonly property real cardWidth: root.compact
                                                  ? 156
                                                  : Math.max(140, (width - cardSpacing * 4) / 5)
                property real scrollX: 0
                onScrollXChanged: touchStudio.requestUiRepaint()
                readonly property real contentW: presetItems.length * cardWidth + (presetItems.length - 1) * cardSpacing
                readonly property real maxScrollX: Math.max(0, contentW - width)
                property int pressedCardIndex: -1

                function cardIndexAt(viewX) {
                    var contentX = viewX + scrollX
                    var stride = cardWidth + cardSpacing
                    var idx = Math.floor(contentX / stride)
                    if (idx < 0 || idx >= presetItems.length) return -1
                    var within = contentX - idx * stride
                    return within <= cardWidth ? idx : -1
                }

                NumberAnimation {
                    id: momentumAnim
                    target: presetViewport
                    property: "scrollX"
                    duration: 280
                    easing.type: Easing.OutCubic
                }

                Row {
                    id: presetRow
                    x: -presetViewport.scrollX
                    height: parent.height
                    spacing: presetViewport.cardSpacing

                    Repeater {
                        model: presetViewport.presetItems

                        Rectangle {
                            width: presetViewport.cardWidth
                            height: presetViewport.height
                            radius: 14
                            color: (presetViewport.pressedCardIndex === index) ? "#262634" : root.cardBg
                            border.width: 1
                            border.color: (presetViewport.pressedCardIndex === index) ? root.accent : root.cardBorder

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: root.compact ? 10 : 14
                                spacing: 3

                                Text {
                                    text: modelData.title
                                    color: "#F2F2F8"
                                    font.pixelSize: root.compact ? 13 : 15
                                    font.bold: true
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                                Text {
                                    text: modelData.sub
                                    color: "#8E8EA2"
                                    font.pixelSize: root.compact ? 10 : 12
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                            }
                        }
                    }
                }

                MouseArea {
                    id: presetStripArea
                    anchors.fill: parent
                    preventStealing: true
                    property real pressX: 0
                    property real startScrollX: 0
                    property real lastX: 0
                    property real lastVelocity: 0
                    property bool didDrag: false

                    onPressed: (mouse) => {
                        momentumAnim.stop()
                        pressX = mouse.x
                        lastX = mouse.x
                        startScrollX = presetViewport.scrollX
                        lastVelocity = 0
                        didDrag = false
                        presetViewport.pressedCardIndex = presetViewport.cardIndexAt(mouse.x)
                    }
                    onPositionChanged: (mouse) => {
                        if (!pressed) return
                        var totalDx = mouse.x - pressX
                        if (!didDrag && Math.abs(totalDx) > 6) {
                            didDrag = true
                            presetViewport.pressedCardIndex = -1
                        }
                        if (didDrag && presetViewport.maxScrollX > 0) {
                            lastVelocity = mouse.x - lastX
                            lastX = mouse.x
                            presetViewport.scrollX = Math.max(0, Math.min(presetViewport.maxScrollX, startScrollX - totalDx))
                        }
                    }
                    onReleased: (mouse) => {
                        var tappedIdx = presetViewport.pressedCardIndex
                        presetViewport.pressedCardIndex = -1
                        if (didDrag) {
                            if (Math.abs(lastVelocity) > 2 && presetViewport.maxScrollX > 0) {
                                momentumAnim.to = Math.max(0, Math.min(presetViewport.maxScrollX, presetViewport.scrollX - lastVelocity * 8))
                                momentumAnim.start()
                            }
                            didDrag = false
                            return
                        }
                        if (tappedIdx >= 0 && tappedIdx < presetViewport.presetItems.length) {
                            var item = presetViewport.presetItems[tappedIdx]
                            if (item.action === "screen") {
                                touchStudio.createScreenSizeCanvas()
                            } else if (item.action === "custom") {
                                root.customModalOpen = true
                            } else {
                                touchStudio.createQuickCanvas(item.w, item.h, item.dpi, item.title)
                            }
                        }
                    }
                    onCanceled: {
                        presetViewport.pressedCardIndex = -1
                        didDrag = false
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

    // Touch-First Custom Canvas Modal (replaces old desktop New Document dialog)
    Rectangle {
        visible: root.customModalOpen
        anchors.fill: parent
        color: "#AA0A0A10"
        z: 20

        MouseArea {
            anchors.fill: parent
            onClicked: root.customModalOpen = false
        }

        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width - 48, 440)
            height: 360
            radius: 20
            color: "#1B1B24"
            border.width: 1
            border.color: "#33FFFFFF"

            MouseArea { anchors.fill: parent } // swallow backdrop clicks

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 20
                spacing: 14

                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "Custom Canvas"; color: "#F4F4FA"; font.pixelSize: 18; font.bold: true; Layout.fillWidth: true }
                    Rectangle {
                        Layout.preferredWidth: 34; Layout.preferredHeight: 34; radius: 9
                        color: "#18FFFFFF"
                        Image { anchors.centerIn: parent; width: 16; height: 16; sourceSize: Qt.size(32, 32); source: "image://touchstudio/icon/close/C8C8D6" }
                        MouseArea { anchors.fill: parent; onClicked: root.customModalOpen = false }
                    }
                }

                // Width x Height + Swap
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        Text { text: "WIDTH (PX)"; color: "#8E8EA4"; font.pixelSize: 10; font.bold: true }
                        Rectangle {
                            Layout.fillWidth: true; Layout.preferredHeight: 40; radius: 10; color: "#121218"; border.width: 1; border.color: "#2C2C3C"
                            TextInput {
                                id: wInput
                                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                                verticalAlignment: TextInput.AlignVCenter
                                color: "#F4F4FA"; font.pixelSize: 14; inputMethodHints: Qt.ImhDigitsOnly
                                text: String(root.customW)
                                onTextChanged: { var v = parseInt(text); if (!isNaN(v) && v >= 64) root.customW = v }
                            }
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 42; Layout.preferredHeight: 40; Layout.alignment: Qt.AlignBottom; radius: 10
                        color: swapArea.pressed ? "#38FFFFFF" : "#1CFFFFFF"
                        Text { anchors.centerIn: parent; text: "⇄"; color: "#EAEAF4"; font.pixelSize: 16 }
                        MouseArea {
                            id: swapArea; anchors.fill: parent
                            onClicked: {
                                var tmp = root.customW; root.customW = root.customH; root.customH = tmp
                                wInput.text = String(root.customW); hInput.text = String(root.customH)
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        Text { text: "HEIGHT (PX)"; color: "#8E8EA4"; font.pixelSize: 10; font.bold: true }
                        Rectangle {
                            Layout.fillWidth: true; Layout.preferredHeight: 40; radius: 10; color: "#121218"; border.width: 1; border.color: "#2C2C3C"
                            TextInput {
                                id: hInput
                                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                                verticalAlignment: TextInput.AlignVCenter
                                color: "#F4F4FA"; font.pixelSize: 14; inputMethodHints: Qt.ImhDigitsOnly
                                text: String(root.customH)
                                onTextChanged: { var v = parseInt(text); if (!isNaN(v) && v >= 64) root.customH = v }
                            }
                        }
                    }
                }

                // DPI Chips
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Text { text: "DPI"; color: "#8E8EA4"; font.pixelSize: 11; font.bold: true; Layout.preferredWidth: 46 }
                    Repeater {
                        model: [72, 150, 300]
                        Rectangle {
                            Layout.fillWidth: true; Layout.preferredHeight: 34; radius: 9
                            color: root.customDpi === modelData ? root.accent : "#18FFFFFF"
                            Text { anchors.centerIn: parent; text: modelData + " DPI"; color: "#FFFFFF"; font.pixelSize: 12; font.bold: root.customDpi === modelData }
                            MouseArea { anchors.fill: parent; onClicked: root.customDpi = modelData }
                        }
                    }
                }

                // Background Chips
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Text { text: "BG"; color: "#8E8EA4"; font.pixelSize: 11; font.bold: true; Layout.preferredWidth: 46 }
                    Repeater {
                        model: [
                            { id: "white", label: "White" },
                            { id: "dark", label: "Dark" },
                            { id: "transparent", label: "Transparent" }
                        ]
                        Rectangle {
                            Layout.fillWidth: true; Layout.preferredHeight: 34; radius: 9
                            color: root.customBg === modelData.id ? root.accent : "#18FFFFFF"
                            Text { anchors.centerIn: parent; text: modelData.label; color: "#FFFFFF"; font.pixelSize: 12; font.bold: root.customBg === modelData.id }
                            MouseArea { anchors.fill: parent; onClicked: root.customBg = modelData.id }
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Rectangle {
                        Layout.preferredWidth: 130; Layout.preferredHeight: 42; radius: 11
                        color: advArea.pressed ? "#33FFFFFF" : "#16FFFFFF"
                        Text { anchors.centerIn: parent; text: "Desktop Dialog..."; color: "#B8B8CC"; font.pixelSize: 12 }
                        MouseArea {
                            id: advArea; anchors.fill: parent
                            onClicked: { root.customModalOpen = false; touchStudio.openNewFileDialog() }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredHeight: 42; radius: 11
                        color: createArea.pressed ? "#2B74E0" : root.accent
                        Text { anchors.centerIn: parent; text: "Create Canvas"; color: "#FFFFFF"; font.pixelSize: 14; font.bold: true }
                        MouseArea {
                            id: createArea; anchors.fill: parent
                            onClicked: {
                                root.customModalOpen = false
                                touchStudio.createCustomCanvas(root.customW, root.customH, root.customDpi, "Custom Canvas", root.customBg)
                            }
                        }
                    }
                }
            }
        }
    }
}
