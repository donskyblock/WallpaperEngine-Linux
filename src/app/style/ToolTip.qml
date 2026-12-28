// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls.impl
import QtQuick.Templates as T

T.ToolTip {
    id: control
    x: parent ? (parent.width - implicitWidth) / 2 : 0; y: -implicitHeight - 4
    implicitWidth: contentWidth + leftPadding + rightPadding; implicitHeight: contentHeight + topPadding + bottomPadding
    margins: 6; padding: 6; leftPadding: 10; rightPadding: 10; delay: 500
    closePolicy: T.Popup.CloseOnEscape | T.Popup.CloseOnPressOutsideParent | T.Popup.CloseOnReleaseOutsideParent
    contentItem: Text { text: control.text; font.pixelSize: 12; color: control.palette.toolTipText; wrapMode: Text.Wrap }
    background: Rectangle { radius: 7; color: control.palette.toolTipBase; border.color: Qt.alpha(control.palette.toolTipText, 0.22) }
}
