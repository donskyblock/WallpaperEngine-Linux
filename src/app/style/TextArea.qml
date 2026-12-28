// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls.impl
import QtQuick.Templates as T

T.TextArea {
    id: control
    implicitWidth: Math.max(contentWidth + leftPadding + rightPadding, 140)
    implicitHeight: Math.max(contentHeight + topPadding + bottomPadding, 60)
    padding: 10
    color: palette.text; selectionColor: palette.highlight; selectedTextColor: "#ffffff"; placeholderTextColor: palette.placeholderText
    PlaceholderText {
        x: control.leftPadding; y: control.topPadding; width: control.width - control.leftPadding - control.rightPadding
        text: control.placeholderText; font: control.font; color: control.placeholderTextColor; elide: Text.ElideRight
        visible: !control.length && !control.preeditText
    }
    background: Rectangle {
        radius: 8; color: Qt.tint(control.palette.window, Qt.alpha(control.palette.text, 0.05))
        border.width: control.activeFocus ? 2 : 1; border.color: control.activeFocus ? control.palette.highlight : Qt.alpha(control.palette.text, 0.15)
    }
}
