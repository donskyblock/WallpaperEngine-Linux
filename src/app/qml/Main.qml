// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: win
    width: 1280
    height: 800
    minimumWidth: 1040
    minimumHeight: 560
    visible: App.windowVisible
    title: qsTr("Wallpaper Engine")
    property int currentPage: startPage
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

    Component.onCompleted: if (App.onboarding) onboarding.open()
    Connections { target: App; function onOnboardingChanged() { if (App.onboarding) onboarding.open() } }
    Connections { target: App; function onToast(message, kind) { toast.show(message, kind) } }

    readonly property var outputModel: [{name: "*", text: qsTr("All displays")}].concat(
        App.displays.map(d => ({name: d.name, text: d.name + "  —  " + d.width + "×" + d.height + (d.refresh > 0 ? " @ " + Math.round(d.refresh) + " Hz" : "")})))
    readonly property var activeHere: App.active.filter(a => App.selectedOutput === "*" || a.output === App.selectedOutput)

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

                Repeater {
                    model: [{t: qsTr("Community"), i: "internet-services", p: 3}, {t: qsTr("My Library"), i: "folder-pictures", p: 1}, {t: qsTr("Creator"), i: "document-edit", p: 4}, {t: qsTr("Steam Workshop"), i: "applications-games", p: 0}]
                    ItemDelegate {
                        Layout.fillWidth: true; Layout.leftMargin: 8; Layout.rightMargin: 8
                        text: modelData.t
                        icon.name: modelData.i
                        highlighted: win.currentPage === modelData.p
                        background: Rectangle { radius: 8; color: parent.highlighted ? Qt.alpha(palette.highlight, 0.22) : parent.hovered ? Qt.alpha(palette.text, 0.07) : "transparent" }
                        onClicked: win.currentPage = modelData.p
                    }
                }
                Item { Layout.fillHeight: true }
                Button {
                    Layout.fillWidth: true; Layout.leftMargin: 8; Layout.rightMargin: 8
                    visible: ["available", "ready", "installed"].indexOf(App.updater.state) >= 0
                    highlighted: true
                    text: App.updater.state === "installed" ? qsTr("Restart to update") : qsTr("Update %1 available").arg(App.updater.latest)
                    onClicked: App.updater.state === "installed" ? App.updater.restart() : win.currentPage = 2
                }
                Switch {
                    Layout.leftMargin: 14
                    text: qsTr("Dark mode")
                    checked: App.theme === "dark" || (App.theme === "system" && palette.window.hslLightness < 0.5)
                    onClicked: App.theme = checked ? "dark" : "light"
                }
                ItemDelegate {
                    Layout.fillWidth: true; Layout.leftMargin: 8; Layout.rightMargin: 8
                    text: qsTr("Settings")
                    icon.name: "preferences-system"
                    highlighted: win.currentPage === 2
                    onClicked: win.currentPage = 2
                }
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
            LibraryPage { onBrowseWorkshop: win.currentPage = 0 }
            SettingsPage { onOpenLogin: login.open() }
            CommunityPage {}
            CreatorPage {}
        }
    }

    // ---- bottom bar: which display, what's playing, stop ----
    footer: ToolBar {
        background: Rectangle { color: palette.window; Rectangle { width: parent.width; height: 1; color: Qt.alpha(palette.text, 0.12) } }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14; anchors.rightMargin: 14
            spacing: 12
            Label { text: qsTr("Apply to"); opacity: 0.7; color: palette.text }
            ComboBox {
                Layout.preferredWidth: 300
                textRole: "text"
                model: win.outputModel
                currentIndex: Math.max(0, win.outputModel.findIndex(o => o.name === App.selectedOutput))
                onActivated: App.selectedOutput = win.outputModel[currentIndex].name
            }
            Label {
                Layout.fillWidth: true
                elide: Text.ElideMiddle
                color: palette.text
                opacity: 0.7
                text: win.activeHere.length === 0 ? qsTr("Nothing playing")
                      : win.activeHere.length === 1 ? qsTr("Playing on %1 · %2").arg(win.activeHere[0].output).arg(win.activeHere[0].path.split("/").slice(-2).join("/"))
                      : qsTr("Playing on %1 displays").arg(win.activeHere.length)
            }
            BusyIndicator { running: App.applying; visible: running; Layout.preferredHeight: 28; Layout.preferredWidth: 28 }
            Button { text: qsTr("Stop"); icon.name: "media-playback-stop"; enabled: win.activeHere.length > 0; onClicked: App.stopWallpaper() }
        }
    }

    SteamLoginDialog { id: login }
    OnboardingDialog { id: onboarding; onOpenLogin: login.open() }

    ToastBar { id: toast; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 20 } z: 100 }
}
