// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: page
    property var selected: null
    property bool ready: false
    signal openSettings()

    readonly property bool needsKey: App.settings.steamApiKey === ""

    function reload() { App.search(searchField.text) }

    Component.onCompleted: { ready = true; if (!needsKey && App.workshop.rowCount() === 0) reload() }
    Connections { target: App; function onSettingsChanged() { if (!page.needsKey && App.workshop.rowCount() === 0) page.reload() } }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        PageHeader {
            title: qsTr("Steam Workshop")
            subtitle: App.workshopTotal > 0 ? qsTr("%1 wallpapers").arg(App.formatCount(App.workshopTotal)) : qsTr("Optional. Needs a Steam account that owns Wallpaper Engine to download.")
            SearchBox { id: searchField; enabled: !page.needsKey; placeholderText: qsTr("Search the Steam Workshop…"); onAccepted: page.reload() }
            TabBar {
                id: typeBar
                enabled: !page.needsKey
                Repeater {
                    model: [{t: qsTr("All"), v: "all"}, {t: qsTr("Video"), v: "Video"}, {t: qsTr("Scene"), v: "Scene"}, {t: qsTr("Web"), v: "Web"}]
                    TabButton { text: modelData.t; width: implicitWidth; onClicked: if (page.ready) App.setTypeFilter(modelData.v) }
                }
            }
            Item { Layout.fillWidth: true }
            ComboBox {
                id: sortBox
                enabled: !page.needsKey
                textRole: "text"; valueRole: "value"
                Accessible.name: qsTr("Sort by")
                model: [{text: qsTr("Most popular"), value: "vote"}, {text: qsTr("Newest"), value: "new"},
                        {text: qsTr("Trending"), value: "trend"}, {text: qsTr("Most subscribed"), value: "subscriptions"}]
                onActivated: if (page.ready) App.setSort(currentValue)
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                CardGrid {
                    id: grid
                    anchors.fill: parent
                    model: App.workshop
                    onAtYEndChanged: if (atYEnd && count > 0) App.loadMore()

                    delegate: Item {
                        width: grid.cellWidth; height: grid.cellHeight
                        WallpaperCard {
                            anchors.fill: parent; anchors.margins: 7
                            title: model.title
                            preview: model.previewUrl
                            kind: model.contentType
                            caption: qsTr("%1 subscribers").arg(App.formatCount(model.subscriptions))
                            selected: page.selected !== null && page.selected.itemId === model.itemId
                            badgeText: model.downloaded ? qsTr("In library") : ""
                            badgeOk: true
                            onClicked: page.selected = App.workshop.get(index)
                        }
                    }

                    footer: Item {
                        width: grid.width; height: App.loadingMore ? 56 : 8
                        BusyIndicator { anchors.centerIn: parent; running: App.loadingMore; visible: running }
                    }
                }

                BusyIndicator { anchors.centerIn: parent; running: App.loadingWorkshop; visible: running; width: 56; height: 56 }

                EmptyState {
                    visible: !App.loadingWorkshop && grid.count === 0
                    icon: "workshop"
                    title: page.needsKey ? qsTr("Add a Steam Web API key to browse the Workshop")
                                         : App.workshopError !== "" ? qsTr("Couldn't load the Workshop") : qsTr("No wallpapers found")
                    text: page.needsKey ? qsTr("A key is free and takes a minute. It only lets this app read public Workshop listings.") : App.workshopError
                    Button {
                        text: page.needsKey ? qsTr("Open Settings") : qsTr("Try again")
                        highlighted: true
                        onClicked: page.needsKey ? page.openSettings() : page.reload()
                    }
                }
            }

            DetailPanel {
                visible: page.selected !== null
                Layout.fillHeight: true
                Layout.preferredWidth: 380
                item: {
                    // keep the "downloaded" flag live while the panel is open
                    App.library.rowCount()
                    return page.selected ? page.selected : ({})
                }
                onCloseRequested: page.selected = null
            }
        }
    }
}
