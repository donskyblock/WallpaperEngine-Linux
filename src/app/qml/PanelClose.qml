// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls

// Close button that stays readable on top of a picture.
ToolButton {
    anchors { right: parent.right; top: parent.top; margins: 10 }
    width: 32; height: 32; padding: 8
    icon.source: "qrc:/icons/ui/close.png"; icon.width: 16; icon.height: 16; icon.color: "white"
    background: Rectangle { radius: 8; color: parent.hovered ? "#e6000000" : "#99000000" }
    Accessible.name: qsTr("Close details")
}
