// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Versions as returned by App.changelog or App.parseNotes().
ColumnLayout {
    id: root
    property var entries: []
    property bool showVersion: true
    spacing: 22
    Repeater {
        model: root.entries
        ColumnLayout {
            required property var modelData
            Layout.fillWidth: true; spacing: 10
            RowLayout {
                visible: root.showVersion; spacing: 10
                Label { text: qsTr("Version %1").arg(modelData.version); font.pixelSize: 16; font.bold: true; color: palette.text }
                Label { text: modelData.date ? Qt.formatDate(new Date(modelData.date + "T12:00:00"), "d MMMM yyyy") : ""; opacity: 0.6; color: palette.text }
            }
            Repeater {
                model: modelData.sections
                ColumnLayout {
                    required property var modelData
                    Layout.fillWidth: true; spacing: 6
                    Rectangle {
                        visible: !!modelData.title
                        implicitWidth: heading.implicitWidth + 18; implicitHeight: 22; radius: 11
                        color: ({Added: "#15803d", Improved: "#5b49d6", Fixed: "#a16207"})[modelData.title] || "#4b5563"
                        Label { id: heading; anchors.centerIn: parent; text: modelData.title || ""; color: "white"; font.pixelSize: 11; font.bold: true }
                    }
                    Repeater {
                        model: modelData.items
                        RowLayout {
                            required property string modelData
                            Layout.fillWidth: true; spacing: 9
                            Rectangle { Layout.alignment: Qt.AlignTop; Layout.topMargin: 8; Layout.leftMargin: 4; implicitWidth: 5; implicitHeight: 5; radius: 3; color: palette.text; opacity: 0.45 }
                            Label { Layout.fillWidth: true; text: modelData; textFormat: Text.PlainText; wrapMode: Text.Wrap; color: palette.text; lineHeight: 1.12 }
                        }
                    }
                }
            }
        }
    }
}
