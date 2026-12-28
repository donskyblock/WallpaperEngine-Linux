// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: win
    width: Math.max(minimumWidth, Number(App.uiState("width", 1280)))
    height: Math.max(minimumHeight, Number(App.uiState("height", 800)))
    minimumWidth: 1040
    minimumHeight: 560
    visible: App.windowVisible
    title: qsTr("Wallpaper Engine")
    // 0 Workshop, 1 Library, 2 Settings, 3 Community, 4 Creator
    property int currentPage: startPage >= 0 ? startPage : Number(App.uiState("page", 3))
    onCurrentPageChanged: if (startPage < 0) App.setUiState("page", currentPage)
    readonly property var colors: App.themeColors
    color: colors.window
    palette {
        window: win.colors.window; windowText: win.colors.text; base: win.colors.base; alternateBase: win.colors.button
        text: win.colors.text; button: win.colors.button; buttonText: win.colors.text; highlight: win.colors.accent
        highlightedText: "#ffffff"; placeholderText: win.colors.muted; mid: win.colors.mid; dark: win.colors.mid
        light: win.colors.button; midlight: win.colors.button; toolTipBase: win.colors.base; toolTipText: win.colors.text; link: win.colors.accent
    }

    // Closing hides to the tray; wallpapers keep running. "Quit" lives in the tray menu.
    onClosing: (close) => { close.accepted = false; App.windowVisible = false }

    onWidthChanged: resized.restart()
    onHeightChanged: resized.restart()
    Timer { id: resized; interval: 600; onTriggered: if (win.visibility === Window.Windowed) { App.setUiState("width", win.width); App.setUiState("height", win.height) } }

    // Wait until the window is on screen: after an update it may have started in the tray.
    function greet() { if (App.windowVisible) { if (App.onboarding) onboarding.open(); else if (App.whatsNew) whatsNew.show(false) } }
    Component.onCompleted: Qt.callLater(greet)
    Connections { target: App; function onOnboardingChanged() { if (App.onboarding) onboarding.open() } function onWindowVisibleChanged() { win.greet() } }
    Connections { target: App; function onToast(message, kind) { toast.show(message, kind) } }

    readonly property var outputModel: [{name: "*", text: qsTr("All displays")}].concat(
        App.displays.map(d => ({name: d.name, text: d.name + "  —  " + d.width + "×" + d.height + (d.refresh > 0 ? " @ " + Math.round(d.refresh) + " Hz" : "")})))
    readonly property var activeHere: App.active.filter(a => App.selectedOutput === "*" || a.output === App.selectedOutput)

    Shortcut { sequence: "Ctrl+1"; onActivated: win.currentPage = 3 }
    Shortcut { sequence: "Ctrl+2"; onActivated: win.currentPage = 1 }
    Shortcut { sequence: "Ctrl+3"; onActivated: win.currentPage = 4 }
    Shortcut { sequence: "Ctrl+4"; onActivated: win.currentPage = 0 }
    Shortcut { sequences: ["Ctrl+5", "Ctrl+,"]; onActivated: win.currentPage = 2 }

    // Rendered underneath an opaque cover, so nobody sees it work.
    Thumbnailer { running: win.visible && win.currentPage === 1 }
    Rectangle { anchors.fill: parent; color: win.colors.window }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // ---- sidebar ----
        Pane {
            Layout.fillHeight: true
            Layout.preferredWidth: 196
            padding: 0
            background: Rectangle {
                color: palette.base
                Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Qt.alpha(palette.text, 0.12) }
            }
            ColumnLayout {
                anchors.fill: parent
                spacing: 2

                RowLayout {
                    Layout.margins: 16; Layout.bottomMargin: 14; spacing: 10
                    Image { source: "qrc:/icons/wpe-linux.png"; sourceSize: Qt.size(32, 32); Layout.preferredWidth: 32; Layout.preferredHeight: 32 }
                    ColumnLayout {
                        spacing: 0
                        Label { text: qsTr("Wallpaper Engine"); font.bold: true; color: palette.text }
                        Label { text: qsTr("for Linux"); font.pixelSize: 11; opacity: 0.55; color: palette.text }
                    }
                }

                component NavItem: ItemDelegate {
                    property int page
                    property string glyph
                    Layout.fillWidth: true; Layout.leftMargin: 8; Layout.rightMargin: 8
                    icon.source: "qrc:/icons/ui/" + glyph + ".png"
                    highlighted: win.currentPage === page
                    font.bold: highlighted
                    onClicked: win.currentPage = page
                }
                NavItem { text: qsTr("Community"); glyph: "community"; page: 3 }
                NavItem { text: qsTr("My Library"); glyph: "library"; page: 1 }
                NavItem { text: qsTr("Creator"); glyph: "creator"; page: 4 }
                NavItem { text: qsTr("Steam Workshop"); glyph: "workshop"; page: 0 }
                Item { Layout.fillHeight: true }
                Button {
                    Layout.fillWidth: true; Layout.leftMargin: 8; Layout.rightMargin: 8; Layout.bottomMargin: 6
                    visible: ["available", "ready", "installed"].indexOf(App.updater.state) >= 0
                    highlighted: true
                    text: App.updater.state === "installed" ? qsTr("Restart to update") : qsTr("Update to %1").arg(App.updater.latest)
                    onClicked: App.updater.state === "installed" ? App.updater.restart() : win.currentPage = 2
                }
                ItemDelegate {
                    readonly property bool dark: App.theme === "dark" || (App.theme === "system" && win.color.hslLightness < 0.5)
                    Layout.fillWidth: true; Layout.leftMargin: 8; Layout.rightMargin: 8
                    text: dark ? qsTr("Light mode") : qsTr("Dark mode")
                    icon.source: dark ? "qrc:/icons/ui/sun.png" : "qrc:/icons/ui/moon.png"
                    onClicked: App.theme = dark ? "light" : "dark"
                }
                NavItem { text: qsTr("Settings"); glyph: "settings"; page: 2 }
                Label {
                    Layout.fillWidth: true; Layout.margins: 14; Layout.topMargin: 6
                    text: App.environmentSummary
                    wrapMode: Text.Wrap; font.pixelSize: 11; opacity: 0.55; color: palette.text
                }
            }
        }

        // ---- pages ----
        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: win.currentPage
            WorkshopPage { onOpenSettings: win.currentPage = 2 }
            LibraryPage {
                onBrowseCommunity: win.currentPage = 3
                onOpenCreator: win.currentPage = 4
                onEditNative: path => { if (creator.openProject(path)) win.currentPage = 4 }
            }
            SettingsPage { onOpenLogin: login.open(); onOpenWhatsNew: whatsNew.show(true) }
            CommunityPage {}
            CreatorPage { id: creator }
        }
    }

    // ---- bottom bar: which display, what's playing, stop ----
    footer: Pane {
        id: bar
        readonly property var now: win.activeHere.length ? win.activeHere[0] : null
        padding: 10; leftPadding: 14; rightPadding: 14
        background: Rectangle { color: win.colors.base; Rectangle { width: parent.width; height: 1; color: Qt.alpha(palette.text, 0.12) } }
        contentItem: RowLayout {
            spacing: 12
            Rectangle {
                implicitWidth: 64; implicitHeight: 36; radius: 6; color: Qt.alpha(palette.text, 0.08); clip: true
                UiIcon { anchors.centerIn: parent; glyph: "library"; size: 16; opacity: 0.4; visible: nowImage.status !== Image.Ready }
                Image { id: nowImage; anchors.fill: parent; source: bar.now && bar.now.preview ? bar.now.preview : ""; sourceSize.width: 128; fillMode: Image.PreserveAspectCrop; asynchronous: true }
            }
            ColumnLayout {
                spacing: 0; Layout.fillWidth: true
                Label { Layout.fillWidth: true; elide: Text.ElideRight; textFormat: Text.PlainText; font.bold: bar.now !== null; color: palette.text; opacity: bar.now ? 1 : 0.65; text: bar.now ? bar.now.title : qsTr("Nothing playing") }
                Label {
                    Layout.fillWidth: true; elide: Text.ElideRight; font.pixelSize: 12; opacity: 0.62; color: palette.text
                    text: win.activeHere.length > 1 ? qsTr("Playing on %1 displays").arg(win.activeHere.length) : bar.now ? qsTr("Playing on %1").arg(bar.now.output) : qsTr("Pick a wallpaper to start")
                }
            }
            BusyIndicator { running: App.applying; visible: running; Layout.preferredHeight: 28; Layout.preferredWidth: 28 }
            ToolButton { icon.source: "qrc:/icons/ui/stop.png"; icon.width: 15; icon.height: 15; enabled: win.activeHere.length > 0; onClicked: App.stopWallpaper(); Accessible.name: qsTr("Stop"); ToolTip.visible: hovered; ToolTip.text: qsTr("Stop") }
            ToolButton { icon.source: "qrc:/icons/ui/shuffle.png"; enabled: App.libraryCount > 0; onClicked: App.playRandom(); Accessible.name: qsTr("Random wallpaper"); ToolTip.visible: hovered; ToolTip.text: qsTr("Random wallpaper") }
            Rectangle { implicitWidth: 1; implicitHeight: 24; color: Qt.alpha(palette.text, 0.14) }
            Label { text: qsTr("Display"); opacity: 0.7; color: palette.text }
            ComboBox {
                Layout.preferredWidth: 250
                textRole: "text"
                Accessible.name: qsTr("Display")
                model: win.outputModel
                currentIndex: Math.max(0, win.outputModel.findIndex(o => o.name === App.selectedOutput))
                onActivated: App.selectedOutput = win.outputModel[currentIndex].name
            }
        }
    }

    WhatsNewDialog { id: whatsNew }
    SteamLoginDialog { id: login }
    OnboardingDialog { id: onboarding; onOpenLogin: login.open() }

    ToastBar { id: toast; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 20 } z: 100 }
}
