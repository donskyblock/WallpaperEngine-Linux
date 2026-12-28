// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls.impl
import QtQuick.Templates as T

T.TabButton {
    id: control
    implicitWidth: implicitContentWidth + leftPadding + rightPadding
    implicitHeight: 28
    leftPadding: 12; rightPadding: 12; spacing: 6
    icon.width: 14; icon.height: 14
    contentItem: IconLabel {
        spacing: control.spacing; icon: control.icon; text: control.text; font: control.font
        color: control.palette.windowText; opacity: control.checked || control.hovered ? 1 : 0.7
    }
    background: Rectangle {
        radius: 7
        color: control.checked ? Qt.alpha(control.palette.highlight, 0.38) : Qt.alpha(control.palette.text, control.hovered ? 0.07 : 0)
        border.width: control.visualFocus ? 2 : 0; border.color: control.palette.highlight
    }
}
