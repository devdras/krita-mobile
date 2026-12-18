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

    property int expandedIndex: -1

    function blendLabel(id) {
        if (id === "normal") return "Normal"
        if (id === "multiply") return "Multiply"
        if (id === "screen") return "Screen"
        if (id === "overlay") return "Overlay"
        if (id === "soft_light_svg") return "Soft Light"
        if (id === "hard_light") return "Hard Light"
        if (id === "add") return "Add"
        if (id === "darken") return "Darken"
        if (id === "lighten") return "Lighten"
        if (id === "color_dodge") return "Color Dodge"
        if (id === "color_burn") return "Color Burn"
        if (id === "linear_burn") return "Linear Burn"
        if (id === "linear_dodge") return "Linear Dodge"
        if (id === "diff") return "Difference"
        if (id === "exclusion") return "Exclusion"
        if (id === "hue") return "Hue"
        if (id === "saturation") return "Saturation"
        if (id === "color") return "Color"
        if (id === "luminize") return "Luminosity"
        if (id === "erase") return "Erase"
        return id
    }

    function activeLayerIndex() {
        for (var i = 0; i < touchStudio.layers.length; ++i) {
            if (touchStudio.layers[i].isActive) return i
        }
        return 0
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
                    text: "Layers"
                    color: "#F4F4FA"
                    font.pixelSize: 16
                    font.bold: true
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    Layout.preferredWidth: 52; Layout.preferredHeight: 34; radius: 8
                    color: grpArea.pressed ? "#38FFFFFF" : "#1AFFFFFF"
                    Text { anchors.centerIn: parent; text: "+Grp"; color: "#E6E6F2"; font.pixelSize: 11; font.weight: Font.Medium }
                    MouseArea { id: grpArea; anchors.fill: parent; onClicked: touchStudio.addGroupLayer() }
                }

                Rectangle {
                    Layout.preferredWidth: 54; Layout.preferredHeight: 34; radius: 8
                    color: mskArea.pressed ? "#38FFFFFF" : "#1AFFFFFF"
                    Text { anchors.centerIn: parent; text: "+Mask"; color: "#E6E6F2"; font.pixelSize: 11; font.weight: Font.Medium }
                    MouseArea { id: mskArea; anchors.fill: parent; onClicked: touchStudio.addTransparencyMask() }
                }

                Rectangle {
                    Layout.preferredWidth: 38; Layout.preferredHeight: 34; radius: 9
                    color: addArea.pressed ? "#2B74E0" : root.accent
                    Image {
                        anchors.centerIn: parent
                        width: 18; height: 18; sourceSize: Qt.size(36, 36)
                        source: "image://touchstudio/icon/add/FFFFFF"
                    }
                    MouseArea { id: addArea; anchors.fill: parent; onClicked: touchStudio.addPaintLayer() }
                }

                Rectangle {
                    Layout.preferredWidth: 34; Layout.preferredHeight: 34; radius: 9
                    color: closeArea.pressed ? "#33FFFFFF" : "#18FFFFFF"
                    Image {
                        anchors.centerIn: parent
                        width: 16; height: 16; sourceSize: Qt.size(32, 32)
                        source: "image://touchstudio/icon/close/C8C8D6"
                    }
                    MouseArea { id: closeArea; anchors.fill: parent; onClicked: touchStudio.closePopover() }
                }
            }

            // Quick Action Bar for Active Layer
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Repeater {
                    model: [
                        { label: "Dup", act: "dup" },
                        { label: "Merge", act: "merge" },
                        { label: "Up", act: "up" },
                        { label: "Down", act: "down" },
                        { label: "Del", act: "del" }
                    ]
                    Rectangle {
                        Layout.fillWidth: true
                        height: 32
                        radius: 8
                        color: actArea.pressed ? "#38FFFFFF" : "#1AFFFFFF"
                        Text {
                            anchors.centerIn: parent
                            text: modelData.label
                            color: modelData.act === "del" ? "#FF6B6B" : "#E6E6F0"
                            font.pixelSize: 12
                            font.weight: Font.Medium
                        }
                        MouseArea {
                            id: actArea
                            anchors.fill: parent
                            onClicked: {
                                if (modelData.act === "dup") touchStudio.duplicateActiveLayer()
                                else if (modelData.act === "merge") touchStudio.mergeActiveLayerDown()
                                else if (modelData.act === "up") touchStudio.moveActiveLayerUp()
                                else if (modelData.act === "down") touchStudio.moveActiveLayerDown()
                                else if (modelData.act === "del") touchStudio.deleteActiveLayer()
                            }
                        }
                    }
                }
            }

            // Scrollable Layer Stack
            ListView {
                id: layerList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 6
                model: touchStudio.layers

                delegate: Rectangle {
                    id: rowCard
                    readonly property int layerIdx: index
                    width: ListView.view.width
                    height: isExpanded ? 248 : 58
                    radius: 12
                    color: modelData.isActive ? "#2A3D8BFF" : (modelData.isGroup ? "#20FFFFFF" : "#15FFFFFF")
                    border.width: 1
                    border.color: modelData.isActive ? root.accent : "#18FFFFFF"

                    property bool isExpanded: (root.expandedIndex === rowCard.layerIdx)

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 8
                        anchors.leftMargin: 8 + (modelData.depth || 0) * 14
                        spacing: 8

                        // Main Row
                        RowLayout {
                            Layout.fillWidth: true
                            height: 38
                            spacing: 8

                            // Live Layer Thumbnail
                            Rectangle {
                                width: 38; height: 34; radius: 7
                                color: "#22222C"
                                border.width: 1
                                border.color: "#33FFFFFF"
                                clip: true

                                Image {
                                    anchors.fill: parent
                                    anchors.margins: 1
                                    fillMode: Image.PreserveAspectFit
                                    smooth: true
                                    asynchronous: true
                                    source: "image://touchstudio/layer/" + index + "?v=" + touchStudio.layerVersion
                                }
                            }

                            // Name + Mode/Opacity Subtitle
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                Text {
                                    text: modelData.name
                                    color: "#F2F2F8"
                                    font.pixelSize: 13
                                    font.weight: modelData.isActive ? Font.DemiBold : Font.Normal
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                                Text {
                                    text: (modelData.isGroup ? "Group • " : (modelData.isMask ? "Mask • " : ""))
                                          + root.blendLabel(modelData.blendMode) + " • " + modelData.opacity + "%"
                                          + (modelData.alphaLocked ? " • αLock" : "")
                                          + (modelData.clippingMask ? " • Clip" : "")
                                          + (modelData.locked ? " • Lock" : "")
                                    color: "#9898AC"
                                    font.pixelSize: 10
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                            }

                            // Expand Options Button (Blend / Opacity / Locks)
                            Rectangle {
                                width: 36; height: 36; radius: 9
                                color: optArea.pressed ? "#38FFFFFF" : "#18FFFFFF"
                                Image {
                                    anchors.centerIn: parent
                                    width: 16; height: 16; sourceSize: Qt.size(32, 32)
                                    source: "image://touchstudio/icon/more/E0E0EE"
                                }
                                MouseArea {
                                    id: optArea
                                    anchors.fill: parent
                                    onClicked: {
                                        touchStudio.selectLayer(rowCard.layerIdx)
                                        root.expandedIndex = (root.expandedIndex === rowCard.layerIdx ? -1 : rowCard.layerIdx)
                                    }
                                }
                            }

                            // Visibility Eye Toggle
                            Rectangle {
                                width: 36; height: 36; radius: 9
                                color: modelData.visible ? "#223D8BFF" : "#12FFFFFF"
                                Image {
                                    anchors.centerIn: parent
                                    width: 18; height: 18; sourceSize: Qt.size(36, 36)
                                    source: "image://touchstudio/icon/"
                                            + (modelData.visible ? "eye/FFFFFF" : "eye-off/686878")
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: touchStudio.toggleLayerVisibility(rowCard.layerIdx)
                                }
                            }
                        }

                        // Expanded Controls: Rename, Opacity, Alpha Lock, Clipping Mask, Lock, Blend Modes
                        ColumnLayout {
                            visible: rowCard.isExpanded
                            Layout.fillWidth: true
                            spacing: 7

                            // Inline Layer Rename
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6
                                Rectangle {
                                    Layout.fillWidth: true; Layout.preferredHeight: 28; radius: 7
                                    color: "#121218"; border.width: 1; border.color: "#2C2C3C"
                                    TextInput {
                                        id: renameInput
                                        anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                                        verticalAlignment: TextInput.AlignVCenter
                                        color: "#F2F2F8"; font.pixelSize: 11
                                        text: modelData.name
                                        onAccepted: touchStudio.renameLayer(rowCard.layerIdx, text)
                                    }
                                }
                                Rectangle {
                                    Layout.preferredWidth: 58; Layout.preferredHeight: 28; radius: 7
                                    color: renArea.pressed ? "#2B74E0" : "#22FFFFFF"
                                    Text { anchors.centerIn: parent; text: "Rename"; color: "#EAEAF4"; font.pixelSize: 10; font.weight: Font.Medium }
                                    MouseArea { id: renArea; anchors.fill: parent; onClicked: touchStudio.renameLayer(rowCard.layerIdx, renameInput.text) }
                                }
                            }

                            // Opacity Slider
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                Text { text: "Opacity"; color: "#B0B0C0"; font.pixelSize: 11 }
                                Item {
                                    Layout.fillWidth: true
                                    height: 26
                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: parent.width; height: 6; radius: 3; color: "#28FFFFFF"
                                        Rectangle {
                                            width: parent.width * (modelData.opacity / 100.0)
                                            height: parent.height; radius: 3; color: root.accent
                                        }
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        preventStealing: true
                                        function setFromX(mx) {
                                            touchStudio.setLayerOpacity(rowCard.layerIdx, Math.max(0.0, Math.min(1.0, mx / width)))
                                        }
                                        onPressed: setFromX(mouse.x)
                                        onPositionChanged: if (pressed) setFromX(mouse.x)
                                    }
                                }
                                Text { text: modelData.opacity + "%"; color: "#EAEAF2"; font.pixelSize: 11; width: 34; horizontalAlignment: Text.AlignRight }
                            }

                            // Alpha Lock, Clipping Mask, & Layer Lock toggles
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Rectangle {
                                    Layout.fillWidth: true; height: 32; radius: 8
                                    color: modelData.alphaLocked ? "#443D8BFF" : "#18FFFFFF"
                                    border.width: modelData.alphaLocked ? 1 : 0
                                    border.color: root.accent
                                    Text { anchors.centerIn: parent; text: "Alpha Lock"; color: "#EFEFF6"; font.pixelSize: 11 }
                                    MouseArea { anchors.fill: parent; onClicked: touchStudio.toggleLayerAlphaLock(rowCard.layerIdx) }
                                }

                                Rectangle {
                                    Layout.fillWidth: true; height: 32; radius: 8
                                    color: modelData.clippingMask ? "#443D8BFF" : "#18FFFFFF"
                                    border.width: modelData.clippingMask ? 1 : 0
                                    border.color: root.accent
                                    Text { anchors.centerIn: parent; text: "Clipping"; color: "#EFEFF6"; font.pixelSize: 11 }
                                    MouseArea { anchors.fill: parent; onClicked: touchStudio.toggleLayerClippingMask(rowCard.layerIdx) }
                                }

                                Rectangle {
                                    Layout.fillWidth: true; height: 32; radius: 8
                                    color: modelData.locked ? "#44FF6B6B" : "#18FFFFFF"
                                    border.width: modelData.locked ? 1 : 0
                                    border.color: "#FF6B6B"
                                    Text { anchors.centerIn: parent; text: "Lock"; color: "#EFEFF6"; font.pixelSize: 11 }
                                    MouseArea { anchors.fill: parent; onClicked: touchStudio.toggleLayerLock(rowCard.layerIdx) }
                                }
                            }

                            // Extra Layer Actions: Select Opaque, Clear, Invert
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Rectangle {
                                    Layout.fillWidth: true; height: 28; radius: 7
                                    color: selOpArea.pressed ? "#38FFFFFF" : "#16FFFFFF"
                                    Text { anchors.centerIn: parent; text: "Select"; color: "#DCDCE8"; font.pixelSize: 10 }
                                    MouseArea { id: selOpArea; anchors.fill: parent; onClicked: { touchStudio.selectLayer(rowCard.layerIdx); touchStudio.selectLayerOpaque() } }
                                }
                                Rectangle {
                                    Layout.fillWidth: true; height: 28; radius: 7
                                    color: clrArea.pressed ? "#38FFFFFF" : "#16FFFFFF"
                                    Text { anchors.centerIn: parent; text: "Clear"; color: "#DCDCE8"; font.pixelSize: 10 }
                                    MouseArea { id: clrArea; anchors.fill: parent; onClicked: { touchStudio.selectLayer(rowCard.layerIdx); touchStudio.triggerClearLayer() } }
                                }
                                Rectangle {
                                    Layout.fillWidth: true; height: 28; radius: 7
                                    color: invArea.pressed ? "#38FFFFFF" : "#16FFFFFF"
                                    Text { anchors.centerIn: parent; text: "Invert"; color: "#DCDCE8"; font.pixelSize: 10 }
                                    MouseArea { id: invArea; anchors.fill: parent; onClicked: { touchStudio.selectLayer(rowCard.layerIdx); touchStudio.invertActiveLayer() } }
                                }
                            }

                            // Blend Mode Quick Strip (20 Krita blend modes)
                            Flickable {
                                Layout.fillWidth: true
                                height: 32
                                contentWidth: blendRow.implicitWidth
                                clip: true
                                Row {
                                    id: blendRow
                                    spacing: 5
                                    Repeater {
                                        model: [
                                            { id: "normal", label: "Normal" },
                                            { id: "multiply", label: "Multiply" },
                                            { id: "screen", label: "Screen" },
                                            { id: "overlay", label: "Overlay" },
                                            { id: "soft_light_svg", label: "Soft Light" },
                                            { id: "hard_light", label: "Hard Light" },
                                            { id: "add", label: "Add" },
                                            { id: "darken", label: "Darken" },
                                            { id: "lighten", label: "Lighten" },
                                            { id: "color_dodge", label: "Color Dodge" },
                                            { id: "color_burn", label: "Color Burn" },
                                            { id: "linear_burn", label: "Linear Burn" },
                                            { id: "linear_dodge", label: "Linear Dodge" },
                                            { id: "diff", label: "Difference" },
                                            { id: "exclusion", label: "Exclusion" },
                                            { id: "hue", label: "Hue" },
                                            { id: "saturation", label: "Saturation" },
                                            { id: "color", label: "Color" },
                                            { id: "luminize", label: "Luminosity" },
                                            { id: "erase", label: "Erase" }
                                        ]
                                        Rectangle {
                                            height: 30
                                            width: bLbl.implicitWidth + 16
                                            radius: 8
                                            color: modelData.id === rowCard.blendId ? root.accent : "#1AFFFFFF"
                                            Text { id: bLbl; anchors.centerIn: parent; text: modelData.label; color: "#F2F2F8"; font.pixelSize: 11 }
                                            MouseArea {
                                                anchors.fill: parent
                                                onClicked: touchStudio.setLayerBlendMode(rowCard.layerIdx, modelData.id)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    property string blendId: modelData.blendMode

                    MouseArea {
                        anchors.fill: parent
                        z: -1
                        onClicked: touchStudio.selectLayer(rowCard.layerIdx)
                    }
                }
            }
        }
    }
}
