// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: root
    property string icon: "library"
    property string title
    property string text
    default property alias actions: row.data
    anchors.centerIn: parent
    width: Math.min(parent.width - 80, 440)
    spacing: 10
    UiIcon { glyph: root.icon; size: 40; opacity: 0.35; Layout.alignment: Qt.AlignHCenter; Layout.bottomMargin: 4 }
    Label { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: root.title; font.pixelSize: 18; font.bold: true; wrapMode: Text.Wrap; color: palette.text }
    Label { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: root.text; visible: text !== ""; wrapMode: Text.Wrap; opacity: 0.65; color: palette.text }
    RowLayout { id: row; spacing: 8; Layout.alignment: Qt.AlignHCenter; Layout.topMargin: 6 }
}
