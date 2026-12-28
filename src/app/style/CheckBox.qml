// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls.impl
import QtQuick.Templates as T

T.CheckBox {
    id: control
    implicitWidth: implicitIndicatorWidth + (text ? implicitContentWidth + spacing : 0) + leftPadding + rightPadding
    implicitHeight: 30
    spacing: 8; opacity: enabled ? 1 : 0.45
    indicator: Rectangle {
        implicitWidth: 18; implicitHeight: 18; radius: 5
        x: control.leftPadding; y: (control.height - height) / 2
        color: control.checked ? Qt.darker(control.palette.highlight, 1.15) : "transparent"
        border.width: control.visualFocus ? 2 : control.checked ? 0 : 1.5
        border.color: control.visualFocus ? control.palette.text : Qt.alpha(control.palette.text, control.hovered ? 0.6 : 0.4)
        IconImage { anchors.centerIn: parent; visible: control.checked; source: "qrc:/icons/ui/check.png"; sourceSize: Qt.size(14, 14); color: "#ffffff" }
    }
    contentItem: Text {
        leftPadding: control.indicator.width + control.spacing
        text: control.text; font: control.font; color: control.palette.windowText; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight
    }
}
