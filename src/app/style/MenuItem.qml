// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls.impl
import QtQuick.Templates as T

T.MenuItem {
    id: control
    implicitWidth: implicitContentWidth + leftPadding + rightPadding
    implicitHeight: visible ? 34 : 0
    leftPadding: 10; rightPadding: 16; spacing: 10
    icon.width: 16; icon.height: 16; icon.color: control.palette.text
    opacity: enabled ? 1 : 0.4
    contentItem: IconLabel { spacing: control.spacing; alignment: Qt.AlignLeft | Qt.AlignVCenter; icon: control.icon; text: control.text; font: control.font; color: control.palette.text }
    background: Rectangle { radius: 7; color: control.highlighted ? Qt.alpha(control.palette.highlight, 0.28) : "transparent" }
}
