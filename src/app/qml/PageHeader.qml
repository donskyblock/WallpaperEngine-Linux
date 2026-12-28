// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Title row with a toolbar underneath, the same on every browsing page.
Pane {
    id: root
    property string title
    property string subtitle
    property alias actions: actionRow.data
    default property alias tools: toolRow.data
    Layout.fillWidth: true
    padding: 18; bottomPadding: 12; topPadding: 16
    background: null
    contentItem: ColumnLayout {
        spacing: 14
        RowLayout {
            spacing: 8
            ColumnLayout {
                spacing: 2; Layout.fillWidth: true
                Label { text: root.title; font.pixelSize: 24; font.bold: true; color: root.palette.text; Layout.fillWidth: true; elide: Text.ElideRight }
                Label { text: root.subtitle; visible: text !== ""; opacity: 0.65; color: root.palette.text; Layout.fillWidth: true; elide: Text.ElideRight }
            }
            RowLayout { id: actionRow; spacing: 8 }
        }
        RowLayout { id: toolRow; spacing: 10; Layout.fillWidth: true }
    }
}
