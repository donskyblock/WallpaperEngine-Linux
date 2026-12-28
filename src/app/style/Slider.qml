// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls.impl
import QtQuick.Templates as T

T.Slider {
    id: control
    implicitWidth: horizontal ? 180 : 22; implicitHeight: horizontal ? 26 : 180
    opacity: enabled ? 1 : 0.45
    handle: Rectangle {
        implicitWidth: 16; implicitHeight: 16; radius: 8; color: "#ffffff"
        x: control.leftPadding + (control.horizontal ? control.visualPosition * (control.availableWidth - width) : (control.availableWidth - width) / 2)
        y: control.topPadding + (control.horizontal ? (control.availableHeight - height) / 2 : control.visualPosition * (control.availableHeight - height))
        border.width: control.visualFocus || control.pressed ? 4 : 2; border.color: control.palette.highlight
    }
    background: Rectangle {
        x: control.leftPadding + (control.horizontal ? 0 : (control.availableWidth - width) / 2)
        y: control.topPadding + (control.horizontal ? (control.availableHeight - height) / 2 : 0)
        width: control.horizontal ? control.availableWidth : 4; height: control.horizontal ? 4 : control.availableHeight
        radius: 2; color: Qt.alpha(control.palette.text, 0.2)
        Rectangle {
            radius: 2; color: control.palette.highlight
            y: control.horizontal ? 0 : control.visualPosition * parent.height
            width: control.horizontal ? control.position * parent.width : 4; height: control.horizontal ? 4 : control.position * parent.height
        }
    }
}
