// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Window
import QtQuick.Controls.impl
import QtQuick.Templates as T

T.Menu {
    id: control
    implicitWidth: Math.max(190, contentWidth + leftPadding + rightPadding)
    implicitHeight: contentHeight + topPadding + bottomPadding
    padding: 5; margins: 6; overlap: 1
    delegate: MenuItem {}
    contentItem: ListView {
        implicitHeight: contentHeight; model: control.contentModel; currentIndex: control.currentIndex
        interactive: Window.window ? contentHeight + control.topPadding + control.bottomPadding > control.height : false; clip: true
    }
    background: Rectangle { radius: 10; color: control.palette.base; border.color: Qt.alpha(control.palette.text, 0.18) }
    enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 90 } }
}
