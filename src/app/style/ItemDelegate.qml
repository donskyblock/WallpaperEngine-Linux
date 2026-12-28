// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls.impl
import QtQuick.Templates as T

T.ItemDelegate {
    id: control
    implicitWidth: implicitContentWidth + leftPadding + rightPadding
    implicitHeight: 36
    leftPadding: 10; rightPadding: 10; spacing: 11
    icon.width: 18; icon.height: 18; icon.color: control.palette.text
    opacity: enabled ? 1 : 0.45
    contentItem: IconLabel {
        spacing: control.spacing; mirrored: control.mirrored; display: control.display; alignment: Qt.AlignLeft | Qt.AlignVCenter
        icon: control.icon; text: control.text; font: control.font; color: control.palette.text
    }
    background: Rectangle {
        radius: 8
        color: control.highlighted ? Qt.alpha(control.palette.highlight, 0.24) : Qt.alpha(control.palette.text, control.down ? 0.12 : control.hovered ? 0.07 : 0)
        border.width: control.visualFocus ? 2 : 0; border.color: control.palette.highlight
    }
}
