/*
 * SPDX-FileCopyrightText: 2026 Krita Touch Contributors
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

import QtQuick 2.15

Item {
    id: host
    anchors.fill: parent

    Loader {
        id: popLoader
        anchors.fill: parent
        asynchronous: false
        source: {
            switch (touchStudio.activePopover) {
            case "wrench":      return "qrc:/touchstudio/qml/WrenchPopover.qml"
            case "tools":       return "qrc:/touchstudio/qml/ToolsPopover.qml"
            case "size":        return "qrc:/touchstudio/qml/BrushSizePopover.qml"
            case "opacity":     return "qrc:/touchstudio/qml/BrushOpacityPopover.qml"
            case "adjustments": return "qrc:/touchstudio/qml/AdjustmentsPopover.qml"
            case "layers":      return "qrc:/touchstudio/qml/LayersPopover.qml"
            case "brushes":     return "qrc:/touchstudio/qml/BrushPopover.qml"
            case "color":       return "qrc:/touchstudio/qml/ColorPopover.qml"
            case "radial":      return "qrc:/touchstudio/qml/RadialMenu.qml"
            case "history":     return "qrc:/touchstudio/qml/UndoHistoryPopover.qml"
            default:            return ""
            }
        }
    }
}
