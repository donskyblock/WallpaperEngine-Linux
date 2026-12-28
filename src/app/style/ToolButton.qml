// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls.impl
import QtQuick.Templates as T

T.ToolButton {
    id: control
    implicitWidth: Math.max(34, implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: 34
    padding: 8; spacing: 6
    icon.width: 18; icon.height: 18; icon.color: control.palette.buttonText
    opacity: enabled ? 1 : 0.35
    contentItem: IconLabel {
        spacing: control.spacing; mirrored: control.mirrored; display: control.display
        icon: control.icon; text: control.text; font: control.font; color: control.palette.buttonText
    }
    background: Rectangle {
        radius: 8
        color: Qt.alpha(control.palette.text, control.down ? 0.16 : control.checked ? 0.13 : control.hovered ? 0.09 : 0)
        border.width: control.visualFocus ? 2 : 0; border.color: control.palette.highlight
    }
}
