// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls.impl
import QtQuick.Templates as T

T.Dialog {
    id: control
    implicitWidth: Math.max(implicitBackgroundWidth, implicitHeaderWidth, contentWidth + leftPadding + rightPadding)
    implicitHeight: contentHeight + topPadding + bottomPadding + (implicitHeaderHeight > 0 ? implicitHeaderHeight + spacing : 0) + (implicitFooterHeight > 0 ? implicitFooterHeight + spacing : 0)
    padding: 20; topPadding: title ? 6 : 20
    background: Rectangle { radius: 14; color: control.palette.base; border.color: Qt.alpha(control.palette.text, 0.16) }
    header: Text {
        visible: control.title; text: control.title; font.pixelSize: 18; font.bold: true; color: control.palette.windowText
        leftPadding: 20; rightPadding: 20; topPadding: 18; bottomPadding: 4; elide: Text.ElideRight
    }
    footer: DialogButtonBox { visible: count > 0 }
    T.Overlay.modal: Rectangle { color: "#99000000" }
    enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 130 } NumberAnimation { property: "scale"; from: 0.97; to: 1; duration: 130; easing.type: Easing.OutCubic } }
    exit: Transition { NumberAnimation { property: "opacity"; to: 0; duration: 90 } }
}
