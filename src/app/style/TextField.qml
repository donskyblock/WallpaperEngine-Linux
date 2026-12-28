// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls.impl
import QtQuick.Templates as T

T.TextField {
    id: control
    implicitWidth: Math.max(implicitBackgroundWidth, contentWidth + leftPadding + rightPadding, 140)
    implicitHeight: 34
    leftPadding: 11; rightPadding: 11
    color: palette.text; selectionColor: palette.highlight; selectedTextColor: "#ffffff"; placeholderTextColor: palette.placeholderText
    verticalAlignment: TextInput.AlignVCenter; selectByMouse: true
    opacity: enabled ? 1 : 0.5
    PlaceholderText {
        x: control.leftPadding; width: control.width - control.leftPadding - control.rightPadding; height: control.height
        text: control.placeholderText; font: control.font; color: control.placeholderTextColor; elide: Text.ElideRight
        verticalAlignment: control.verticalAlignment; visible: !control.length && !control.preeditText; renderType: control.renderType
    }
    background: Rectangle {
        radius: 8
        color: Qt.tint(control.palette.window, Qt.alpha(control.palette.text, 0.05))
        border.width: control.activeFocus ? 2 : 1
        border.color: control.activeFocus ? control.palette.highlight : Qt.alpha(control.palette.text, control.hovered ? 0.28 : 0.15)
    }
}
