// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls.impl
import QtQuick.Templates as T

// Shown as one segmented control rather than separate tabs.
T.TabBar {
    id: control
    implicitWidth: contentWidth + leftPadding + rightPadding
    implicitHeight: 34
    padding: 3; spacing: 2
    contentItem: ListView {
        model: control.contentModel; currentIndex: control.currentIndex; spacing: control.spacing
        orientation: ListView.Horizontal; boundsBehavior: Flickable.StopAtBounds; flickableDirection: Flickable.AutoFlickIfNeeded; snapMode: ListView.SnapToItem
    }
    background: Rectangle { radius: 9; color: Qt.alpha(control.palette.text, 0.07) }
}
