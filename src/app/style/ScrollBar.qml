// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls.impl
import QtQuick.Templates as T

T.ScrollBar {
    id: control
    implicitWidth: 12; implicitHeight: 12
    padding: 3; minimumSize: 0.06
    visible: policy === T.ScrollBar.AlwaysOn || (policy === T.ScrollBar.AsNeeded && size < 1)
    contentItem: Rectangle {
        implicitWidth: 6; implicitHeight: 6; radius: 3
        color: control.palette.text; opacity: control.pressed ? 0.55 : control.hovered ? 0.42 : 0.2
        Behavior on opacity { NumberAnimation { duration: 120 } }
    }
}
