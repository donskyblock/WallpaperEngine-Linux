// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: page
    property string selectedKey: ""
    readonly property var kinds: ["", "native", "video", "image"]
    readonly property var shown: {
        const words = search.text.toLowerCase().split(/\s+/).filter(w => w), kind = kinds[typeBar.currentIndex], origin = originBox.currentValue || ""
        return App.catalog.entries.filter(e => (!kind || e.type === kind) && (!origin || e.origin === origin)
            && words.every(w => (e.title + " " + (e.author || "") + " " + (e.description || "") + " " + (e.tags || []).join(" ")).toLowerCase().indexOf(w) >= 0))
    }
    readonly property var selectedItem: App.catalog.entries.find(e => e.key === selectedKey) || null
    function originName(o) { return o === "official" ? qsTr("Official") : o === "custom" ? qsTr("Your catalogue") : qsTr("Community") }
    function share() { App.openExternal("https://wpe.donsb.xyz/wallpapers#share") }

    // Ask for the catalogue the first time someone looks at it, not at startup.
    property bool asked: false
    onVisibleChanged: look()
    Component.onCompleted: look()
    function look() { if (visible && App.windowVisible && !asked) { asked = true; App.catalog.refresh() } }
    Connections { target: App; function onWindowVisibleChanged() { page.look() } }

    Dialog {
        id: extraDialog
        modal: true; anchors.centerIn: Overlay.overlay; width: 520
        title: qsTr("Your own catalogue")
        onOpened: address.text = App.catalog.extraUrl
        contentItem: ColumnLayout {
            spacing: 12
            Label { Layout.fillWidth: true; wrapMode: Text.Wrap; opacity: 0.75; text: qsTr("Show wallpapers from another catalogue next to the main one. Nobody from this project has checked it, so only add one you trust.") }
            TextField { id: address; Layout.fillWidth: true; placeholderText: "https://…/catalog.json"; onAccepted: App.catalog.addExtra(text) }
            Label { Layout.fillWidth: true; visible: text !== ""; text: App.catalog.extraError; color: "#e05252"; wrapMode: Text.Wrap }
            Label { Layout.fillWidth: true; visible: App.catalog.extraUrl !== "" && App.catalog.extraError === ""; wrapMode: Text.Wrap; opacity: 0.75; text: qsTr("Showing %1 wallpapers from this catalogue.").arg(App.catalog.entries.filter(e => e.origin === "custom").length) }
            RowLayout {
                Layout.topMargin: 6
                Button { visible: App.catalog.extraUrl !== ""; text: qsTr("Remove"); flat: true; onClicked: { App.catalog.removeExtra(); address.clear() } }
                Item { Layout.fillWidth: true }
                Button { text: qsTr("Close"); onClicked: extraDialog.close() }
                Button { text: App.catalog.busy ? qsTr("Loading…") : qsTr("Add"); highlighted: true; enabled: !App.catalog.busy && address.text.trim() !== "" && address.text.trim() !== App.catalog.extraUrl; onClicked: App.catalog.addExtra(address.text) }
            }
        }
    }

    RowLayout {
        anchors.fill: parent; spacing: 0
        ColumnLayout {
            Layout.fillWidth: true; Layout.fillHeight: true; spacing: 0
            PageHeader {
                title: qsTr("Community")
                subtitle: qsTr("Free wallpapers from this project and its community. No Steam needed.")
                actions: [
                    Button { text: qsTr("Share yours"); icon.source: "qrc:/icons/ui/import.png"; onClicked: page.share() },
                    ToolButton {
                        id: moreButton
                        icon.source: "qrc:/icons/ui/more.png"; Accessible.name: qsTr("More"); onClicked: moreMenu.popup(moreButton, 0, height + 4)
                        Menu {
                            id: moreMenu
                            MenuItem { text: qsTr("Reload"); icon.source: "qrc:/icons/ui/refresh.png"; enabled: !App.catalog.busy; onTriggered: App.catalog.refresh() }
                            MenuItem { text: qsTr("Your own catalogue…"); icon.source: "qrc:/icons/ui/plus.png"; onTriggered: extraDialog.open() }
                            MenuItem { text: qsTr("Open on the website"); icon.source: "qrc:/icons/ui/external.png"; onTriggered: App.openExternal("https://wpe.donsb.xyz/wallpapers") }
                        }
                    }
                ]
                SearchBox { id: search; objectName: "communitySearch"; placeholderText: qsTr("Search wallpapers…") }
                TabBar { id: typeBar; Repeater { model: [qsTr("All"), qsTr("Native"), qsTr("Video"), qsTr("Image")]; TabButton { required property string modelData; text: modelData; width: implicitWidth } } }
                ComboBox {
                    id: originBox
                    textRole: "text"; valueRole: "value"
                    model: [{text: qsTr("Everyone"), value: ""}, {text: qsTr("Official"), value: "official"}, {text: qsTr("Community"), value: "community"}].concat(App.catalog.extraUrl ? [{text: qsTr("Your catalogue"), value: "custom"}] : [])
                    Accessible.name: qsTr("Made by")
                }
                Item { Layout.fillWidth: true }
                Label { visible: App.catalog.entries.length > 0 && page.selectedItem === null; text: page.shown.length === 1 ? qsTr("1 wallpaper") : qsTr("%1 wallpapers").arg(page.shown.length); opacity: 0.6; color: palette.text }
            }
            Pane {
                visible: App.catalog.error !== "" && App.catalog.entries.length > 0
                Layout.fillWidth: true; Layout.leftMargin: 18; Layout.rightMargin: 18; Layout.bottomMargin: 10; padding: 10
                background: Rectangle { radius: 8; color: Qt.alpha("#f59e0b", 0.16) }
                contentItem: RowLayout {
                    Label { Layout.fillWidth: true; wrapMode: Text.Wrap; color: palette.text; text: qsTr("Could not refresh the catalogue, so this is the last copy.") }
                    Button { text: qsTr("Try again"); enabled: !App.catalog.busy; onClicked: App.catalog.refresh() }
                }
            }
            Item {
                Layout.fillWidth: true; Layout.fillHeight: true
                CardGrid {
                    id: grid
                    anchors.fill: parent
                    model: page.shown
                    delegate: Item {
                        required property var modelData
                        width: grid.cellWidth; height: grid.cellHeight
                        WallpaperCard {
                            readonly property bool here: App.installedKeys[modelData.key] !== undefined
                            anchors.fill: parent; anchors.margins: 7
                            title: modelData.title; preview: modelData.previewUrl; kind: modelData.type
                            caption: modelData.origin === "official" ? qsTr("Official") : modelData.author || page.originName(modelData.origin)
                            badgeText: here ? qsTr("In library") : ""; badgeOk: true
                            progress: App.catalog.installing === modelData.key ? App.catalog.progress : -1
                            selected: page.selectedKey === modelData.key
                            onClicked: page.selectedKey = selected ? "" : modelData.key
                        }
                    }
                }
                BusyIndicator { anchors.centerIn: parent; running: App.catalog.busy && App.catalog.entries.length === 0; visible: running; width: 48; height: 48 }
                EmptyState {
                    visible: !App.catalog.busy && page.shown.length === 0
                    icon: App.catalog.entries.length ? "search" : "community"
                    title: App.catalog.entries.length ? qsTr("Nothing matches") : qsTr("Couldn't load the catalogue")
                    text: App.catalog.entries.length ? qsTr("Try fewer words or another type.") : App.catalog.error
                    Button { visible: App.catalog.entries.length > 0; text: qsTr("Clear filters"); onClicked: { search.clear(); typeBar.currentIndex = 0; originBox.currentIndex = 0 } }
                    Button { visible: App.catalog.entries.length === 0; highlighted: true; text: qsTr("Try again"); onClicked: App.catalog.refresh() }
                }
            }
        }
        CatalogPanel { visible: page.selectedItem !== null; Layout.fillHeight: true; Layout.preferredWidth: 340; item: page.selectedItem || ({}); onCloseRequested: page.selectedKey = "" }
    }
}
