// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls.impl
import QtQuick.Templates as T

T.DialogButtonBox {
    id: control
    implicitWidth: contentItem.implicitWidth + leftPadding + rightPadding; implicitHeight: 34 + topPadding + bottomPadding
    padding: 20; topPadding: 0; spacing: 8; alignment: Qt.AlignRight
    delegate: Button { highlighted: T.DialogButtonBox.buttonRole === T.DialogButtonBox.AcceptRole }
    contentItem: ListView { implicitWidth: contentWidth; model: control.contentModel; spacing: control.spacing; orientation: ListView.Horizontal; interactive: false }
}
