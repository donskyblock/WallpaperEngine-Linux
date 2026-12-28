// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Details of one catalogue entry.
Pane {
    id: root
    property var item: ({})
    readonly property bool installed: App.installedKeys[item.key] !== undefined
    readonly property bool installing: App.catalog.installing !== "" && App.catalog.installing === item.key
    signal closeRequested()
    padding: 0
    background: Rectangle { color: root.palette.base; Rectangle { width: 1; height: parent.height; color: Qt.alpha(root.palette.text, 0.12) } }
    contentItem: ColumnLayout {
        spacing: 0
        ScrollView {
            id: scroll
            Layout.fillWidth: true; Layout.fillHeight: true; contentWidth: availableWidth; clip: true
            ColumnLayout {
                width: scroll.availableWidth; spacing: 14
                Item {
                    Layout.fillWidth: true; Layout.preferredHeight: Math.round(width * 9 / 16)
                    Rectangle { anchors.fill: parent; color: Qt.alpha(root.palette.text, 0.06) }
                    Image { anchors.fill: parent; source: root.item.previewUrl || ""; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                    TypeBadge { anchors { left: parent.left; top: parent.top; margins: 12 } kind: root.item.type || "" }
                    PanelClose { onClicked: root.closeRequested() }
                }
                ColumnLayout {
                    Layout.fillWidth: true; Layout.leftMargin: 18; Layout.rightMargin: 18; Layout.bottomMargin: 18; spacing: 12
                    ColumnLayout {
                        spacing: 3
                        Label { Layout.fillWidth: true; text: root.item.title || ""; font.bold: true; font.pixelSize: 20; wrapMode: Text.Wrap; color: root.palette.text }
                        Label { Layout.fillWidth: true; text: qsTr("by %1").arg(root.item.author || qsTr("unknown")); wrapMode: Text.Wrap; opacity: 0.7; color: root.palette.text }
                    }
                    Label { Layout.fillWidth: true; visible: text !== ""; text: root.item.description || ""; textFormat: Text.PlainText; wrapMode: Text.Wrap; opacity: 0.85; color: root.palette.text }
                    GridLayout {
                        columns: 2; columnSpacing: 20; rowSpacing: 7; Layout.fillWidth: true
                        Repeater {
                            model: [
                                [qsTr("From"), ({official: qsTr("Official"), community: qsTr("Community"), custom: qsTr("Your catalogue")})[root.item.origin] || ""],
                                [qsTr("Licence"), root.item.license || qsTr("Not specified")],
                                [qsTr("Download"), App.formatBytes(root.item.totalBytes || 0)],
                                [qsTr("Credit"), root.item.credits || ""]
                            ].filter(r => r[1] !== "").reduce((a, r) => a.concat(r), [])
                            Label {
                                required property int index
                                required property string modelData
                                text: modelData; textFormat: Text.PlainText; wrapMode: Text.Wrap; color: root.palette.text; opacity: index % 2 ? 1 : 0.6
                                Layout.fillWidth: index % 2 === 1; Layout.alignment: Qt.AlignTop
                            }
                        }
                    }
                    Flow {
                        Layout.fillWidth: true; spacing: 6; visible: (root.item.tags || []).length > 0
                        Repeater {
                            model: root.item.tags || []
                            Rectangle {
                                required property string modelData
                                height: 22; width: tag.implicitWidth + 16; radius: 11; color: Qt.alpha(root.palette.text, 0.09)
                                Label { id: tag; anchors.centerIn: parent; text: modelData; font.pixelSize: 11; color: root.palette.text }
                            }
                        }
                    }
                    Label {
                        Layout.fillWidth: true; wrapMode: Text.Wrap; font.pixelSize: 12; opacity: 0.6; color: root.palette.text
                        text: root.item.origin === "official" ? qsTr("Made for this project and downloaded from its GitHub repository.")
                              : qsTr("Downloads from the creator's own hosting. The files are checked against the ones that were reviewed.")
                        visible: root.item.origin !== "custom"
                    }
                }
            }
        }
        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Qt.alpha(root.palette.text, 0.12) }
        ColumnLayout {
            Layout.fillWidth: true; Layout.margins: 16; spacing: 8
            Button { visible: root.installed; Layout.fillWidth: true; highlighted: true; text: qsTr("Apply wallpaper"); icon.source: "qrc:/icons/ui/play.png"; enabled: !App.applying; onClicked: App.applyCatalogKey(root.item.key) }
            Button {
                visible: !root.installed && !root.installing; Layout.fillWidth: true; highlighted: true
                enabled: App.catalog.installing === ""; text: enabled ? qsTr("Add to library") : qsTr("Waiting for another download…"); icon.source: "qrc:/icons/ui/download.png"
                onClicked: App.catalog.install(root.item.key)
            }
            RowLayout {
                visible: root.installing; spacing: 10
                ProgressBar { Layout.fillWidth: true; value: App.catalog.progress }
                Label { text: Math.round(App.catalog.progress * 100) + "%"; opacity: 0.7; color: root.palette.text }
                Button { text: qsTr("Cancel"); onClicked: App.catalog.cancelInstall() }
            }
            RowLayout {
                spacing: 8
                Button { Layout.fillWidth: true; visible: !!root.item.homepage; flat: true; text: qsTr("Creator's page"); icon.source: "qrc:/icons/ui/external.png"; onClicked: App.openExternal(root.item.homepage) }
                Button {
                    Layout.fillWidth: true; visible: root.item.origin === "community"; flat: true; text: qsTr("Report")
                    onClicked: App.openExternal("https://github.com/donskyblock/WallpaperEngine-Linux/issues/new?title=" + encodeURIComponent("Report wallpaper: " + root.item.id))
                }
            }
        }
    }
}
