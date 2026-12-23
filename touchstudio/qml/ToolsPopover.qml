/*
 * SPDX-FileCopyrightText: 2026 Krita Touch Contributors
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

import QtQuick 2.15
import QtQuick.Layouts 1.15

Item {
    id: root
    anchors.fill: parent

    property string category: "all" // "all" | "create" | "guides" | "edit" | "view"
    readonly property color accent: "#3D8BFF"

    component ToolTile: Rectangle {
        id: tile
        property string title: ""
        property string subtitle: ""
        property bool active: false
        signal clicked()

        Layout.fillWidth: true
        implicitHeight: 44
        radius: 11
        color: tArea.pressed ? "#38FFFFFF" : (active ? "#333D8BFF" : "#15FFFFFF")
        border.width: active ? 1 : 0
        border.color: root.accent

        ColumnLayout {
            anchors.fill: parent
            anchors.leftMargin: 11
            anchors.rightMargin: 11
            spacing: 1
            Item { Layout.fillHeight: true }
            Text {
                text: tile.title
                color: tile.active ? "#FFFFFF" : "#EFEFF6"
                font.pixelSize: 12
                font.weight: tile.active ? Font.Bold : Font.Medium
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            Text {
                visible: tile.subtitle.length > 0
                text: tile.subtitle
                color: tile.active ? "#A8CCFF" : "#8C8CA2"
                font.pixelSize: 10
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            Item { Layout.fillHeight: true }
        }

        MouseArea {
            id: tArea
            anchors.fill: parent
            onClicked: tile.clicked()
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
            spacing: 8

            // Header
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "Tools"
                    color: "#F4F4FA"
                    font.pixelSize: 16
                    font.bold: true
                    Layout.fillWidth: true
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

            // Infinite Painter-style Category Bar: All | Create | Guides | Edit | View
            RowLayout {
                Layout.fillWidth: true
                spacing: 4

                Repeater {
                    model: [
                        { id: "all", label: "All" },
                        { id: "create", label: "Create" },
                        { id: "guides", label: "Guides" },
                        { id: "edit", label: "Edit" },
                        { id: "view", label: "View" }
                    ]
                    Rectangle {
                        Layout.fillWidth: true
                        height: 30
                        radius: 8
                        color: root.category === modelData.id ? root.accent : "#18FFFFFF"
                        Text {
                            anchors.centerIn: parent
                            text: modelData.label
                            color: root.category === modelData.id ? "#FFFFFF" : "#BDBDD0"
                            font.pixelSize: 11
                            font.bold: root.category === modelData.id
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                root.category = modelData.id
                                toolsFlick.contentY = 0
                                touchStudio.requestUiRepaint()
                            }
                        }
                    }
                }
            }

            Flickable {
                id: toolsFlick
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: width
                contentHeight: toolsCol.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                pressDelay: 80
                clip: true
                onContentYChanged: touchStudio.requestUiRepaint()

                ColumnLayout {
                    id: toolsCol
                    width: parent.width
                    spacing: 9

                    // ============================================================
                    // 1. CREATE (Shapes, Fills, Gradients, Text — Infinite Painter order)
                    // ============================================================
                    Text {
                        visible: root.category === "all" || root.category === "create"
                        text: "CREATE"
                        color: "#7E7E94"
                        font.pixelSize: 10
                        font.bold: true
                    }

                    GridLayout {
                        visible: root.category === "all" || root.category === "create"
                        Layout.fillWidth: true
                        columns: 2
                        rowSpacing: 6
                        columnSpacing: 6

                        ToolTile {
                            title: "Line"
                            subtitle: "Straight line"
                            active: touchStudio.activeTool === "shape" && touchStudio.activeNativeToolId === "KritaShape/KisToolLine"
                            onClicked: touchStudio.selectNativeTool("KritaShape/KisToolLine", "shape")
                        }
                        ToolTile {
                            title: "Rectangle"
                            subtitle: "Box / square"
                            active: touchStudio.activeTool === "shape" && touchStudio.activeNativeToolId === "KritaShape/KisToolRectangle"
                            onClicked: touchStudio.selectNativeTool("KritaShape/KisToolRectangle", "shape")
                        }
                        ToolTile {
                            title: "Ellipse"
                            subtitle: "Circle / oval"
                            active: touchStudio.activeTool === "shape" && touchStudio.activeNativeToolId === "KritaShape/KisToolEllipse"
                            onClicked: touchStudio.selectNativeTool("KritaShape/KisToolEllipse", "shape")
                        }
                        ToolTile {
                            title: "Curve (Bezier)"
                            subtitle: "Smooth path"
                            active: touchStudio.activeTool === "shape" && touchStudio.activeNativeToolId === "KisToolPath"
                            onClicked: touchStudio.selectNativeTool("KisToolPath", "shape")
                        }
                        ToolTile {
                            title: "Polygon"
                            subtitle: "Multi-point shape"
                            active: touchStudio.activeTool === "shape" && touchStudio.activeNativeToolId === "KisToolPolygon"
                            onClicked: touchStudio.selectNativeTool("KisToolPolygon", "shape")
                        }
                        ToolTile {
                            title: "Gradient"
                            subtitle: "Linear / radial"
                            active: touchStudio.activeTool === "gradient"
                            onClicked: touchStudio.selectNativeTool("KritaFill/KisToolGradient", "gradient")
                        }
                        ToolTile {
                            title: "ColorDrop Fill"
                            subtitle: "Tap region to fill"
                            active: touchStudio.activeTool === "fill"
                            onClicked: touchStudio.selectFillTool()
                        }
                        ToolTile {
                            title: "Enclose & Fill"
                            subtitle: "Lasso-fill region"
                            active: touchStudio.activeTool === "enclose_fill"
                            onClicked: touchStudio.selectNativeTool("KisToolEncloseAndFill", "enclose_fill")
                        }
                        ToolTile {
                            Layout.columnSpan: 2
                            title: "Text"
                            subtitle: "Add & edit typography"
                            active: touchStudio.activeTool === "text"
                            onClicked: touchStudio.selectTextTool()
                        }
                    }

                    // ============================================================
                    // 2. GUIDES & SYMMETRY
                    // ============================================================
                    Text {
                        visible: root.category === "all" || root.category === "guides"
                        text: "GUIDES & SYMMETRY"
                        color: "#7E7E94"
                        font.pixelSize: 10
                        font.bold: true
                    }

                    GridLayout {
                        visible: root.category === "all" || root.category === "guides"
                        Layout.fillWidth: true
                        columns: 2
                        rowSpacing: 6
                        columnSpacing: 6

                        ToolTile {
                            title: "Mirror Horizontal"
                            subtitle: touchStudio.mirrorHorizontal ? "Active" : "Vertical axis"
                            active: touchStudio.mirrorHorizontal
                            onClicked: touchStudio.toggleMirrorHorizontal()
                        }
                        ToolTile {
                            title: "Mirror Vertical"
                            subtitle: touchStudio.mirrorVertical ? "Active" : "Horizontal axis"
                            active: touchStudio.mirrorVertical
                            onClicked: touchStudio.toggleMirrorVertical()
                        }
                        ToolTile {
                            title: "Radial Symmetry"
                            subtitle: "Multibrush / Kaleidoscope"
                            active: touchStudio.activeTool === "multibrush"
                            onClicked: touchStudio.selectMultibrushTool()
                        }
                        ToolTile {
                            title: "Assistants & Guides"
                            subtitle: "Perspective / Rulers"
                            active: touchStudio.activeTool === "assistant"
                            onClicked: touchStudio.selectAssistantTool()
                        }
                        ToolTile {
                            Layout.columnSpan: 2
                            title: "Wrap-Around Pattern"
                            subtitle: touchStudio.wrapAroundMode ? "Seamless tiling ON" : "Tile canvas seamlessly"
                            active: touchStudio.wrapAroundMode
                            onClicked: touchStudio.toggleWrapAroundMode()
                        }
                    }

                    // ============================================================
                    // 3. EDIT & TRANSFORM
                    // ============================================================
                    Text {
                        visible: root.category === "all" || root.category === "edit"
                        text: "EDIT & TRANSFORM"
                        color: "#7E7E94"
                        font.pixelSize: 10
                        font.bold: true
                    }

                    GridLayout {
                        visible: root.category === "all" || root.category === "edit"
                        Layout.fillWidth: true
                        columns: 2
                        rowSpacing: 6
                        columnSpacing: 6

                        ToolTile {
                            title: "Selection"
                            subtitle: "Freehand / Rect / Auto"
                            active: touchStudio.activeTool === "selection"
                            onClicked: touchStudio.selectSelectionTool()
                        }
                        ToolTile {
                            title: "Transform"
                            subtitle: "Free / Warp / Liquify"
                            active: touchStudio.activeTool === "transform"
                            onClicked: touchStudio.selectTransformTool()
                        }
                        ToolTile {
                            title: "Smart Patch"
                            subtitle: "Content-aware remove"
                            active: touchStudio.activeTool === "smart_patch"
                            onClicked: touchStudio.selectNativeTool("KritaShape/KisToolSmartPatch", "smart_patch")
                        }
                        ToolTile {
                            title: "Crop Canvas"
                            subtitle: "Drag handles"
                            active: touchStudio.activeTool === "crop"
                            onClicked: touchStudio.selectCropTool()
                        }
                        ToolTile {
                            title: "Adjustments"
                            subtitle: "HSL / Curves / Blur"
                            onClicked: touchStudio.toggleAdjustmentsPanel()
                        }
                        ToolTile {
                            title: "Eyedropper"
                            subtitle: "Sample color"
                            active: touchStudio.activeTool === "eyedropper"
                            onClicked: touchStudio.selectEyedropper()
                        }
                    }

                    // ============================================================
                    // 4. VIEW & STUDIO
                    // ============================================================
                    Text {
                        visible: root.category === "all" || root.category === "view"
                        text: "VIEW & STUDIO"
                        color: "#7E7E94"
                        font.pixelSize: 10
                        font.bold: true
                    }

                    GridLayout {
                        visible: root.category === "all" || root.category === "view"
                        Layout.fillWidth: true
                        columns: 2
                        rowSpacing: 6
                        columnSpacing: 6

                        ToolTile {
                            title: "Reference Images"
                            subtitle: "Pin & trace on canvas"
                            active: touchStudio.activeTool === "reference"
                            onClicked: touchStudio.selectReferenceTool()
                        }
                        ToolTile {
                            title: "Animation Assist"
                            subtitle: touchStudio.animationAssistVisible ? "Timeline ON" : "Timeline OFF"
                            active: touchStudio.animationAssistVisible
                            onClicked: {
                                touchStudio.animationAssistVisible = !touchStudio.animationAssistVisible
                                touchStudio.closePopover()
                            }
                        }
                        ToolTile {
                            title: "Tool Options"
                            subtitle: touchStudio.toolOptionsVisible ? "Drawer ON" : "Native Krita panel"
                            active: touchStudio.toolOptionsVisible
                            onClicked: touchStudio.toggleToolOptions()
                        }
                        ToolTile {
                            title: "Hide HUD"
                            subtitle: "Fullscreen canvas"
                            onClicked: touchStudio.hudVisible = false
                        }
                    }
                }
            }
        }
    }
}
