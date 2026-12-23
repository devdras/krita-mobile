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

    property string currentTab: "file"
    property bool confirmCloseOpen: false
    property string resizeMode: "" // "" | "image" | "canvas"
    readonly property color accent: "#3D8BFF"

    component MenuRow: Rectangle {
        id: row
        property string title: ""
        property string badge: ""
        property bool active: false
        signal triggered()

        Layout.fillWidth: true
        implicitHeight: 38
        radius: 10
        color: rowArea.pressed ? "#33FFFFFF" : (active ? "#2C3D8BFF" : "#14FFFFFF")
        border.width: active ? 1 : 0
        border.color: root.accent

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12

            Text {
                Layout.fillWidth: true
                text: row.title
                color: "#F0F0F5"
                font.pixelSize: 13
                font.weight: Font.Medium
            }
            Text {
                visible: row.badge.length > 0
                text: row.badge
                color: root.accent
                font.pixelSize: 11
                font.bold: true
            }
        }

        MouseArea {
            id: rowArea
            anchors.fill: parent
            onClicked: row.triggered()
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: 18
        color: "#F217171F"
        border.width: 1
        border.color: "#33FFFFFF"

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 10

            // Top Header + Close
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "Krita Touch"
                    color: "#F4F4FA"
                    font.pixelSize: 16
                    font.bold: true
                    Layout.fillWidth: true
                }
                Rectangle {
                    width: 36; height: 36; radius: 9
                    color: closeArea.pressed ? "#33FFFFFF" : "#18FFFFFF"
                    Image {
                        anchors.centerIn: parent
                        width: 16; height: 16; sourceSize: Qt.size(32, 32)
                        source: "image://touchstudio/icon/close/C8C8D6"
                    }
                    MouseArea { id: closeArea; anchors.fill: parent; onClicked: touchStudio.closePopover() }
                }
            }

            // Always-Available Tablet / Desktop Mode Switcher
            Rectangle {
                Layout.fillWidth: true
                height: 44
                radius: 12
                color: "#121218"
                border.width: 1
                border.color: "#2B2B3A"

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 4
                    spacing: 4

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 9
                        color: touchStudio.touchStudioEnabled ? root.accent : "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: "Tablet UI"
                            color: touchStudio.touchStudioEnabled ? "#FFFFFF" : "#9A9AAE"
                            font.pixelSize: 13
                            font.bold: touchStudio.touchStudioEnabled
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: touchStudio.touchStudioEnabled = true
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 9
                        color: !touchStudio.touchStudioEnabled ? root.accent : "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: "Desktop UI"
                            color: !touchStudio.touchStudioEnabled ? "#FFFFFF" : "#9A9AAE"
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

            // Category Tabs: File | Edit | View | Image | Prefs
            RowLayout {
                Layout.fillWidth: true
                spacing: 4

                Repeater {
                    model: [
                        { id: "file", label: "File" },
                        { id: "edit", label: "Edit" },
                        { id: "view", label: "View" },
                        { id: "image", label: "Image" },
                        { id: "prefs", label: "Prefs" }
                    ]
                    Rectangle {
                        Layout.fillWidth: true
                        height: 32
                        radius: 8
                        color: root.currentTab === modelData.id ? root.accent : "#18FFFFFF"
                        Text {
                            anchors.centerIn: parent
                            text: modelData.label
                            color: root.currentTab === modelData.id ? "#FFFFFF" : "#BDBDD0"
                            font.pixelSize: 11
                            font.bold: root.currentTab === modelData.id
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: root.currentTab = modelData.id
                        }
                    }
                }
            }

            // Scrollable Tab Body (works cleanly on short phone landscape screens too)
            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: width
                contentHeight: tabBodyCol.implicitHeight
                clip: true

                ColumnLayout {
                    id: tabBodyCol
                    width: parent.width
                    spacing: 6

            // FILE TAB
            ColumnLayout {
                visible: root.currentTab === "file"
                Layout.fillWidth: true
                spacing: 6

                MenuRow { title: "New Canvas (Screen Size)"; onTriggered: { touchStudio.closePopover(); touchStudio.createScreenSizeCanvas() } }
                MenuRow { title: "New Square Canvas (2048px)"; onTriggered: { touchStudio.closePopover(); touchStudio.createQuickCanvas(2048, 2048, 300, "Square Canvas") } }
                MenuRow { title: "Open File..."; onTriggered: { touchStudio.closePopover(); touchStudio.openFileDialog() } }
                MenuRow { title: "Save (.kra)"; badge: "KRA"; onTriggered: touchStudio.triggerSave() }
                MenuRow { title: "Export (.png / .psd / .jpg)"; badge: "EXPORT"; onTriggered: touchStudio.triggerExport() }
                MenuRow { title: "Render Animation Video"; badge: "MP4"; onTriggered: touchStudio.animExportVideo() }
                MenuRow { title: "Export Time-Lapse Video"; badge: "REC"; onTriggered: touchStudio.exportTimeLapse() }
                MenuRow {
                    title: "Close to Gallery"
                    onTriggered: {
                        if (touchStudio.documentModified) {
                            root.confirmCloseOpen = true
                        } else {
                            touchStudio.triggerGallery()
                        }
                    }
                }

                // Inline Touch Unsaved-Changes Bar (replaces old desktop QMessageBox)
                Rectangle {
                    visible: root.confirmCloseOpen
                    Layout.fillWidth: true
                    Layout.preferredHeight: 74
                    radius: 10
                    color: "#22FF6B6B"
                    border.width: 1
                    border.color: "#66FF6B6B"

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 8
                        spacing: 6
                        Text { text: "Save changes before closing?"; color: "#F4F4FA"; font.pixelSize: 11; font.bold: true }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            Rectangle {
                                Layout.fillWidth: true; Layout.preferredHeight: 30; radius: 7; color: root.accent
                                Text { anchors.centerIn: parent; text: "Save"; color: "#FFFFFF"; font.pixelSize: 11; font.bold: true }
                                MouseArea { anchors.fill: parent; onClicked: { root.confirmCloseOpen = false; touchStudio.saveAndCloseDocument() } }
                            }
                            Rectangle {
                                Layout.fillWidth: true; Layout.preferredHeight: 30; radius: 7; color: "#AAFF4D4D"
                                Text { anchors.centerIn: parent; text: "Discard"; color: "#FFFFFF"; font.pixelSize: 11; font.bold: true }
                                MouseArea { anchors.fill: parent; onClicked: { root.confirmCloseOpen = false; touchStudio.closeDocumentDiscarding() } }
                            }
                            Rectangle {
                                Layout.fillWidth: true; Layout.preferredHeight: 30; radius: 7; color: "#22FFFFFF"
                                Text { anchors.centerIn: parent; text: "Cancel"; color: "#E0E0EE"; font.pixelSize: 11 }
                                MouseArea { anchors.fill: parent; onClicked: root.confirmCloseOpen = false }
                            }
                        }
                    }
                }
            }

            // EDIT TAB
            ColumnLayout {
                visible: root.currentTab === "edit"
                Layout.fillWidth: true
                spacing: 6

                MenuRow { title: "Undo"; onTriggered: touchStudio.triggerUndo() }
                MenuRow { title: "Redo"; onTriggered: touchStudio.triggerRedo() }
                MenuRow { title: "Cut"; onTriggered: touchStudio.triggerAction("edit_cut") }
                MenuRow { title: "Copy"; onTriggered: touchStudio.triggerAction("edit_copy") }
                MenuRow { title: "Copy Merged"; onTriggered: touchStudio.triggerAction("copy_merged") }
                MenuRow { title: "Paste"; onTriggered: touchStudio.triggerAction("edit_paste") }
                MenuRow { title: "Clear Active Layer"; onTriggered: touchStudio.triggerClearLayer() }
            }

            // VIEW TAB
            ColumnLayout {
                visible: root.currentTab === "view"
                Layout.fillWidth: true
                spacing: 6

                MenuRow {
                    title: "Animation Assist Bar"
                    badge: touchStudio.animationAssistVisible ? "ON" : "OFF"
                    active: touchStudio.animationAssistVisible
                    onTriggered: {
                        touchStudio.animationAssistVisible = !touchStudio.animationAssistVisible
                        touchStudio.closePopover()
                    }
                }
                MenuRow {
                    title: "Tool Options Drawer"
                    badge: touchStudio.toolOptionsVisible ? "ON" : "OFF"
                    active: touchStudio.toolOptionsVisible
                    onTriggered: touchStudio.toggleToolOptions()
                }
                MenuRow {
                    title: "Record Time-Lapse"
                    badge: touchStudio.recordingTimeLapse ? "REC" : "OFF"
                    active: touchStudio.recordingTimeLapse
                    onTriggered: touchStudio.toggleTimeLapseRecording()
                }
                MenuRow { title: "Show / Hide Grid"; onTriggered: touchStudio.triggerAction("view_grid") }
                MenuRow { title: "Snap to Grid"; onTriggered: touchStudio.triggerAction("view_snap_to_grid") }
                MenuRow { title: "Flip Canvas Horizontally"; onTriggered: touchStudio.triggerFlipCanvas() }
                MenuRow { title: "Reset Zoom & Rotation"; onTriggered: touchStudio.triggerResetView() }
                MenuRow { title: "Hide HUD (Fullscreen)"; onTriggered: touchStudio.hudVisible = false }
            }

            // IMAGE / LAYER TAB
            ColumnLayout {
                visible: root.currentTab === "image"
                Layout.fillWidth: true
                spacing: 6

                MenuRow { title: "Insert Image as Layer"; onTriggered: touchStudio.triggerAction("import_layer_from_file") }
                MenuRow { title: "Reference Images Tool"; onTriggered: touchStudio.selectReferenceTool() }
                MenuRow { title: "Add Text"; onTriggered: touchStudio.selectTextTool() }
                MenuRow { title: "Crop Tool"; onTriggered: touchStudio.selectCropTool() }
                MenuRow {
                    title: "Resize Image"
                    badge: touchStudio.canvasWidth > 0 ? (touchStudio.canvasWidth + "×" + touchStudio.canvasHeight) : ""
                    onTriggered: {
                        resizeW.text = String(touchStudio.canvasWidth > 0 ? touchStudio.canvasWidth : 2048)
                        resizeH.text = String(touchStudio.canvasHeight > 0 ? touchStudio.canvasHeight : 2048)
                        root.resizeMode = "image"
                    }
                }
                MenuRow {
                    title: "Resize Canvas"
                    onTriggered: {
                        resizeW.text = String(touchStudio.canvasWidth > 0 ? touchStudio.canvasWidth : 2048)
                        resizeH.text = String(touchStudio.canvasHeight > 0 ? touchStudio.canvasHeight : 2048)
                        root.resizeMode = "canvas"
                    }
                }
                Rectangle {
                    visible: root.resizeMode.length > 0
                    Layout.fillWidth: true
                    Layout.preferredHeight: 86
                    radius: 10
                    color: "#1E1E2B"
                    border.width: 1
                    border.color: root.accent

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 8
                        spacing: 6
                        Text {
                            text: root.resizeMode === "image" ? "Resize Image (Scale)" : "Resize Canvas (Centered)"
                            color: "#F0F0FA"; font.pixelSize: 11; font.bold: true
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            Rectangle {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; radius: 7; color: "#121218"; border.width: 1; border.color: "#2C2C3C"
                                TextInput { id: resizeW; anchors.fill: parent; anchors.leftMargin: 8; verticalAlignment: TextInput.AlignVCenter; color: "#FFFFFF"; font.pixelSize: 12; inputMethodHints: Qt.ImhDigitsOnly }
                            }
                            Text { text: "×"; color: "#9898AC"; font.pixelSize: 12 }
                            Rectangle {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; radius: 7; color: "#121218"; border.width: 1; border.color: "#2C2C3C"
                                TextInput { id: resizeH; anchors.fill: parent; anchors.leftMargin: 8; verticalAlignment: TextInput.AlignVCenter; color: "#FFFFFF"; font.pixelSize: 12; inputMethodHints: Qt.ImhDigitsOnly }
                            }
                            Rectangle {
                                Layout.preferredWidth: 56; Layout.preferredHeight: 32; radius: 7; color: root.accent
                                Text { anchors.centerIn: parent; text: "Apply"; color: "#FFFFFF"; font.pixelSize: 11; font.bold: true }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        var w = parseInt(resizeW.text); var h = parseInt(resizeH.text)
                                        if (!isNaN(w) && !isNaN(h) && w >= 64 && h >= 64) {
                                            if (root.resizeMode === "image") touchStudio.resizeImage(w, h)
                                            else touchStudio.resizeCanvas(w, h)
                                        }
                                        root.resizeMode = ""
                                    }
                                }
                            }
                        }
                    }
                }
                MenuRow { title: "Flatten Image"; onTriggered: touchStudio.flattenImageDirect() }
            }

            // PREFS TAB
            ColumnLayout {
                visible: root.currentTab === "prefs"
                Layout.fillWidth: true
                spacing: 6

                MenuRow {
                    title: "Finger Painting (Touch)"
                    badge: touchStudio.fingerPainting ? "ON" : "STYLUS ONLY"
                    active: touchStudio.fingerPainting
                    onTriggered: touchStudio.fingerPainting = !touchStudio.fingerPainting
                }
                // Dock Edge Position: Top | Left | Right (mobile landscape / left-right handed)
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    Text { text: "TOOLBAR DOCK POSITION"; color: "#8E8EA4"; font.pixelSize: 10; font.bold: true }
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 38
                        radius: 10
                        color: "#14FFFFFF"
                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 3
                            spacing: 4
                            Repeater {
                                model: [
                                    { id: "top", label: "Top" },
                                    { id: "bottom", label: "Bottom" },
                                    { id: "left", label: "Left" },
                                    { id: "right", label: "Right" },
                                    { id: "float", label: "Float" }
                                ]
                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: 8
                                    color: touchStudio.dockEdge === modelData.id ? root.accent : "transparent"
                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.label
                                        color: touchStudio.dockEdge === modelData.id ? "#FFFFFF" : "#C8C8DA"
                                        font.pixelSize: 11
                                        font.bold: touchStudio.dockEdge === modelData.id
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        onClicked: touchStudio.dockEdge = modelData.id
                                    }
                                }
                            }
                        }
                    }
                }

                MenuRow {
                    title: "Rotate Floating Toolbar"
                    badge: touchStudio.floatVertical ? "VERTICAL" : "HORIZONTAL"
                    active: touchStudio.dockEdge === "float"
                    onTriggered: touchStudio.toggleFloatOrientation()
                }

                MenuRow {
                    title: "Undo Pill Side"
                    badge: touchStudio.leftHanded ? "RIGHT" : "LEFT"
                    onTriggered: touchStudio.leftHanded = !touchStudio.leftHanded
                }
                MenuRow {
                    title: "Reset Toolbar Positions"
                    onTriggered: { touchStudio.resetToolbarLayout(); touchStudio.closePopover() }
                }
                MenuRow {
                    title: "Krita Full Settings (Desktop)..."
                    onTriggered: touchStudio.triggerAction("options_configure")
                }
            }
                }
            }
        }
    }
}
