// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls.impl
import QtQuick.Templates as T

T.Switch {
    id: control
    implicitWidth: implicitIndicatorWidth + (text ? implicitContentWidth + spacing : 0) + leftPadding + rightPadding
    implicitHeight: 34
    spacing: 10; opacity: enabled ? 1 : 0.45
    indicator: Rectangle {
        implicitWidth: 40; implicitHeight: 22; radius: 11
        x: control.leftPadding; y: (control.height - height) / 2
        color: control.checked ? Qt.darker(control.palette.highlight, 1.15) : Qt.alpha(control.palette.text, 0.22)
        border.width: control.visualFocus ? 2 : 0; border.color: control.palette.text
        Behavior on color { ColorAnimation { duration: 120 } }
        Rectangle {
            width: 16; height: 16; radius: 8; y: 3; color: "#ffffff"
            x: 3 + control.visualPosition * 18
            Behavior on x { enabled: !control.down; NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        }
    }
    contentItem: Text {
        leftPadding: control.indicator.width + control.spacing
        text: control.text; font: control.font; color: control.palette.windowText; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight
    }
}
