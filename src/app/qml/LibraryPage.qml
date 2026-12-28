// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs

Item {
    id: page
    signal browseCommunity()
    signal openCreator()
    signal editNative(string path)

    readonly property var kinds: ["all", "native", "video", "image", "scene", "web"]
    function refilter() { App.filterLibrary(searchField.text, kinds[typeBar.currentIndex]) }
    function importFiles(urls) {
        for (const url of urls)
            if (App.studio.importMedia(url.toString()) === "") App.toast(App.studio.error, "error")
    }
    Component.onCompleted: { sortBox.currentIndex = App.uiState("librarySort", "newest") === "name" ? 1 : 0; App.sortLibrary(sortBox.currentValue || "newest") }

    FileDialog {
        id: fileDialog
        title: qsTr("Choose images or videos")
        fileMode: FileDialog.OpenFiles
        nameFilters: [qsTr("Wallpapers (*.png *.jpg *.jpeg *.webp *.gif *.mp4 *.webm *.mkv *.mov)"), qsTr("All files (*)")]
        onAccepted: page.importFiles(selectedFiles)
    }
    Menu {
        id: cardMenu
        property int row: -1
        property var item: ({})
        function show(at, index) { row = index; item = App.library.get(index); popup(at, 0, at.height + 4) }
        MenuItem { text: qsTr("Apply"); icon.source: "qrc:/icons/ui/play.png"; onTriggered: App.applyLibraryItem(cardMenu.row) }
        MenuItem { visible: cardMenu.item.contentType === "native"; text: qsTr("Edit in Creator"); icon.source: "qrc:/icons/ui/edit.png"; onTriggered: page.editNative(cardMenu.item.path) }
        MenuItem { text: qsTr("Open folder"); icon.source: "qrc:/icons/ui/folder.png"; onTriggered: App.openFolder(cardMenu.item.path) }
        MenuItem { visible: !!cardMenu.item.folder; text: qsTr("Move to bin…"); icon.source: "qrc:/icons/ui/trash.png"; onTriggered: { removeDialog.path = cardMenu.item.path; removeDialog.name = cardMenu.item.title; removeDialog.open() } }
    }
    Dialog {
        id: removeDialog
        property string path
        property string name
        modal: true; anchors.centerIn: Overlay.overlay; width: 440
        title: qsTr("Move to bin?")
        contentItem: ColumnLayout {
            spacing: 18
            Label { Layout.fillWidth: true; wrapMode: Text.Wrap; textFormat: Text.PlainText; text: qsTr("\"%1\" will leave your library and stop playing. You can get it back from your desktop's bin.").arg(removeDialog.name) }
            RowLayout {
                Item { Layout.fillWidth: true }
                Button { text: qsTr("Cancel"); onClicked: removeDialog.close() }
                Button {
                    text: qsTr("Move to bin"); highlighted: true
                    onClicked: {
                        // The list may have changed while this was open, so find the wallpaper again.
                        for (let i = 0; i < App.library.rowCount(); ++i) if (App.library.get(i).path === removeDialog.path) { App.removeLibraryItem(i); break }
                        removeDialog.close()
                    }
                }
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent; spacing: 0
        PageHeader {
            title: qsTr("My Library")
            subtitle: App.libraryCount === 1 ? qsTr("1 wallpaper") : qsTr("%1 wallpapers").arg(App.libraryCount)
            actions: [
                ToolButton { icon.source: "qrc:/icons/ui/refresh.png"; Accessible.name: qsTr("Rescan"); onClicked: App.refreshLibrary(); ToolTip.visible: hovered; ToolTip.text: qsTr("Look for new files") },
                Button { text: qsTr("Import media…"); highlighted: true; icon.source: "qrc:/icons/ui/plus.png"; onClicked: fileDialog.open() }
            ]
            SearchBox { id: searchField; placeholderText: qsTr("Search your library…"); onTextChanged: page.refilter() }
            TabBar {
                id: typeBar
                Repeater { model: [qsTr("All"), qsTr("Native"), qsTr("Video"), qsTr("Image"), qsTr("Scene"), qsTr("Web")]; TabButton { required property string modelData; text: modelData; width: implicitWidth } }
                onCurrentIndexChanged: page.refilter()
            }
            Item { Layout.fillWidth: true }
            ComboBox {
                id: sortBox
                textRole: "text"; valueRole: "value"; Accessible.name: qsTr("Sort by")
                model: [{text: qsTr("Newest first"), value: "newest"}, {text: qsTr("Name"), value: "name"}]
                onActivated: { App.sortLibrary(currentValue); App.setUiState("librarySort", currentValue) }
            }
        }
        Item {
            Layout.fillWidth: true; Layout.fillHeight: true
            CardGrid {
                id: grid
                anchors.fill: parent
                model: App.library
                delegate: Item {
                    width: grid.cellWidth; height: grid.cellHeight
                    WallpaperCard {
                        anchors.fill: parent; anchors.margins: 7
                        title: model.title; preview: model.previewUrl; kind: model.contentType
                        caption: model.author !== "" ? qsTr("by %1").arg(model.author) : model.workshopId !== "" ? qsTr("Steam Workshop") : qsTr("Your file")
                        active: model.active; badgeText: model.active ? qsTr("Playing") : ""
                        hoverHint: model.active ? "" : qsTr("Click to apply")
                        hasMenu: true
                        onClicked: App.applyLibraryItem(index)
                        onMenuRequested: at => cardMenu.show(at, index)
                    }
                }
            }
            EmptyState {
                visible: grid.count === 0
                icon: App.libraryCount ? "search" : "library"
                title: App.libraryCount ? qsTr("Nothing matches") : qsTr("Your library is empty")
                text: App.libraryCount ? qsTr("Try fewer words or another type.") : qsTr("Pick a ready-made wallpaper, drop your own images and videos here, or build one in Creator.")
                Button { visible: App.libraryCount > 0; text: qsTr("Clear filters"); onClicked: { searchField.clear(); typeBar.currentIndex = 0 } }
                Button { visible: App.libraryCount === 0; text: qsTr("Browse wallpapers"); highlighted: true; onClicked: page.browseCommunity() }
                Button { visible: App.libraryCount === 0; text: qsTr("Open Creator"); onClicked: page.openCreator() }
            }
        }
    }
    DropArea {
        anchors.fill: parent
        onEntered: drag => { if (!drag.hasUrls) drag.accepted = false }
        onDropped: drop => { drop.accept(); page.importFiles(drop.urls) }
        Rectangle {
            anchors.fill: parent; anchors.margins: 12; radius: 14; visible: parent.containsDrag
            color: Qt.alpha(palette.window, 0.92); border.width: 2; border.color: palette.highlight
            EmptyState { icon: "import"; title: qsTr("Drop to add to your library"); text: qsTr("Images and videos. The originals stay where they are.") }
        }
    }
}
