// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls.impl
import QtQuick.Templates as T

T.Button {
    id: control
    readonly property color accent: control.palette.highlight
    readonly property bool strong: control.highlighted || control.checked
    implicitWidth: Math.max(implicitBackgroundWidth, implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: 34
    leftPadding: 14; rightPadding: 14; spacing: 7
    icon.width: 16; icon.height: 16
    icon.color: strong ? "#ffffff" : control.palette.buttonText
    opacity: enabled ? 1 : 0.45
    contentItem: IconLabel {
        spacing: control.spacing; mirrored: control.mirrored; display: control.display
        icon: control.icon; text: control.text; font: control.font
        color: control.strong ? "#ffffff" : control.palette.buttonText
    }
    background: Rectangle {
        radius: 8
        color: control.strong ? Qt.darker(control.accent, control.down ? 1.5 : control.hovered ? 1.18 : 1.3)
             : control.flat ? Qt.alpha(control.palette.text, control.down ? 0.14 : control.hovered ? 0.08 : 0)
             : Qt.tint(control.palette.button, Qt.alpha(control.palette.text, control.down ? 0.16 : control.hovered ? 0.09 : 0))
        border.width: control.visualFocus ? 2 : control.strong || control.flat ? 0 : 1
        border.color: control.visualFocus ? control.palette.text : Qt.alpha(control.palette.text, 0.10)
        Behavior on color { ColorAnimation { duration: 90 } }
    }
}
