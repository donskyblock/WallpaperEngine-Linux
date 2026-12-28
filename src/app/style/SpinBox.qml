// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls.impl
import QtQuick.Templates as T

T.SpinBox {
    id: control
    implicitWidth: 118; implicitHeight: 34
    leftPadding: 34; rightPadding: 34; editable: true
    opacity: enabled ? 1 : 0.45
    validator: IntValidator { bottom: Math.min(control.from, control.to); top: Math.max(control.from, control.to) }
    contentItem: TextInput {
        text: control.displayText; font: control.font; color: control.palette.text; selectionColor: control.palette.highlight; selectedTextColor: "#ffffff"
        horizontalAlignment: Qt.AlignHCenter; verticalAlignment: Qt.AlignVCenter; readOnly: !control.editable; validator: control.validator; inputMethodHints: control.inputMethodHints
    }
    component Step: Rectangle {
        property bool on: false
        property bool hot: false
        property string sign
        width: 30; height: control.height - 4; y: 2; radius: 7; opacity: on ? 1 : 0.3
        color: Qt.alpha(control.palette.text, hot ? 0.12 : 0)
        Text { anchors.centerIn: parent; text: parent.sign; color: control.palette.text; font.pixelSize: 17 }
    }
    down.indicator: Step { x: 2; sign: "−"; on: control.value > control.from; hot: control.down.hovered }
    up.indicator: Step { x: control.width - width - 2; sign: "+"; on: control.value < control.to; hot: control.up.hovered }
    background: Rectangle {
        radius: 8; color: Qt.tint(control.palette.window, Qt.alpha(control.palette.text, 0.05))
        border.width: control.activeFocus ? 2 : 1; border.color: control.activeFocus ? control.palette.highlight : Qt.alpha(control.palette.text, 0.15)
    }
}
