// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

TextField {
    id: field
    rightPadding: clearButton.visible ? 34 : 11
    leftPadding: 34
    Layout.fillWidth: true
    Layout.minimumWidth: 150
    Layout.maximumWidth: 320
    Accessible.name: placeholderText
    Shortcut { sequences: [StandardKey.Find]; enabled: field.visible; onActivated: { field.forceActiveFocus(); field.selectAll() } }
    Keys.onEscapePressed: field.clear()
    UiIcon { glyph: "search"; x: 11; size: 15; anchors.verticalCenter: parent.verticalCenter; opacity: 0.6 }
    ToolButton {
        id: clearButton
        visible: field.text !== ""
        anchors { right: parent.right; rightMargin: 3; verticalCenter: parent.verticalCenter }
        width: 28; height: 28; padding: 6; focusPolicy: Qt.NoFocus
        icon.source: "qrc:/icons/ui/close.png"; icon.width: 13; icon.height: 13
        Accessible.name: qsTr("Clear")
        onClicked: field.clear()
    }
}
