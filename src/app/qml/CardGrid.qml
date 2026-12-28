// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Grid of wallpaper cards sized to the window. Keeps its place when the model reloads.
GridView {
    id: grid
    readonly property int columns: Math.max(1, Math.floor(width / 255))
    property real keepY: 0
    leftMargin: 11; rightMargin: 11; topMargin: 2; bottomMargin: 14
    clip: true
    cellWidth: Math.floor((width - leftMargin - rightMargin) / columns)
    cellHeight: Math.round((cellWidth - 14) * 9 / 16) + 62
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: ScrollBar {}
    Connections {
        target: grid.model && grid.model.modelAboutToBeReset ? grid.model : null
        function onModelAboutToBeReset() { grid.keepY = grid.contentY }
        function onModelReset() { Qt.callLater(() => { grid.contentY = Math.max(grid.originY - grid.topMargin, Math.min(grid.keepY, grid.contentHeight - grid.height + grid.bottomMargin)) }) }
    }
}
