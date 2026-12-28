// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls.impl
import QtQuick.Templates as T

T.ProgressBar {
    id: control
    implicitWidth: 160; implicitHeight: 6
    contentItem: Item {
        clip: true
        Rectangle {
            height: parent.height; radius: 3; color: control.palette.highlight
            width: control.indeterminate ? parent.width * 0.3 : control.position * parent.width
            NumberAnimation on x { running: control.indeterminate && control.visible; from: -control.width * 0.3; to: control.width; duration: 1200; loops: Animation.Infinite; onRunningChanged: if (!running) target.x = 0 }
        }
    }
    background: Rectangle { radius: 3; color: Qt.alpha(control.palette.text, 0.15) }
}
