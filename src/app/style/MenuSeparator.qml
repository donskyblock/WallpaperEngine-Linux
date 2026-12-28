// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls.impl
import QtQuick.Templates as T

T.MenuSeparator {
    implicitHeight: 9; implicitWidth: 100
    id: control
    contentItem: Item { Rectangle { anchors.centerIn: parent; width: parent.width; height: 1; color: Qt.alpha(control.palette.text, 0.14) } }
}
