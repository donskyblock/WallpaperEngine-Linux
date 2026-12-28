// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs

Item {
    id: page
    signal openLogin()
    signal openWhatsNew()

    readonly property bool onGnome: App.desktopId === "GNOME" || App.desktopId === "Budgie" || App.desktopId === "Pantheon"
    readonly property bool onPlasma: App.desktopId === "KDE Plasma"

    // What the fields showed when they were last loaded, so only real edits are saved.
    property var loaded: ({})
    readonly property var fields: ({
        steamApiKey: keyField.text.trim(), downloadDir: dirField.text, audioEnabled: audioSwitch.checked, volume: Math.round(volumeSlider.value),
        fpsLimit: fpsSpin.value, restoreOnStart: restoreSwitch.checked, placementOverride: placementBox.model[Math.max(0, placementBox.currentIndex)].value
    })
    readonly property var edits: { const e = {}; for (const k in fields) if (loaded[k] !== undefined && loaded[k] !== fields[k]) e[k] = fields[k]; return e }
    readonly property bool dirty: Object.keys(edits).length > 0

    function load() {
        const s = App.settings
        loaded = {}
        keyField.text = s.steamApiKey
        dirField.text = s.downloadDir
        audioSwitch.checked = s.audioEnabled
        volumeSlider.value = s.volume
        fpsSpin.value = s.fpsLimit
        restoreSwitch.checked = s.restoreOnStart
        placementBox.currentIndex = Math.max(0, placementBox.model.findIndex(m => m.value === s.placementOverride))
        loaded = fields
    }
    function save() { if (dirty) { App.saveSettings(edits); load() } }
    Component.onCompleted: load()
    Connections { target: App; function onSettingsChanged() { if (!page.dirty) page.load() } }
    Shortcut { sequences: [StandardKey.Save]; enabled: page.visible; onActivated: page.save() }

    FolderDialog {
        id: folderDialog
        title: qsTr("Choose a download folder")
        onAccepted: dirField.text = selectedFolder.toString().replace(/^file:\/\//, "")
    }

    ScrollView {
        id: scroll
        anchors { left: parent.left; right: parent.right; top: parent.top; bottom: saveBar.visible ? saveBar.top : parent.bottom }
        contentWidth: availableWidth
        contentHeight: column.implicitHeight + 40
        clip: true
        ColumnLayout {
            id: column
            width: Math.min(scroll.availableWidth - 48, 760)
            x: Math.max(24, (scroll.availableWidth - width) / 2)
            y: 20
            spacing: 16

            Label { text: qsTr("Settings"); font.pixelSize: 24; font.bold: true; color: palette.text }

            Section {
                title: qsTr("Appearance")
                RowLayout {
                    Label { text: qsTr("Theme"); color: palette.text; Layout.preferredWidth: 120 }
                    ComboBox {
                        readonly property var values: ["dark", "light", "system"]
                        model: [qsTr("Dark"), qsTr("Light"), qsTr("Follow desktop (restart to fully apply)")]
                        Layout.preferredWidth: 320
                        currentIndex: values.indexOf(App.theme)
                        onActivated: App.theme = values[currentIndex]
                    }
                }
            }

            Section {
                title: qsTr("Updates")
                subtitle: qsTr("Checks GitHub releases. Nothing installs until you say so.")
                Label {
                    Layout.fillWidth: true; wrapMode: Text.Wrap; color: palette.text
                    text: ({idle: qsTr("Version %1").arg(Qt.application.version), checking: qsTr("Checking…"), current: qsTr("You are up to date (%1).").arg(Qt.application.version),
                            available: qsTr("Version %1 is available.").arg(App.updater.latest), downloading: qsTr("Downloading… %1%").arg(Math.round(App.updater.progress * 100)),
                            ready: qsTr("Downloaded and checksum verified."), installing: qsTr("Installing…")})[App.updater.state] || App.updater.message
                }
                Label { Layout.fillWidth: true; visible: App.updater.state === "available" && !App.updater.canInstall; wrapMode: Text.Wrap; color: palette.text; text: qsTr("This copy is a source build or distro package, so update it the way you installed it.") }
                ChangeList { id: notes; Layout.fillWidth: true; visible: App.updater.state === "available" && entries.length > 0; entries: App.updater.notes ? App.parseNotes(App.updater.notes).slice(0, 1) : []; showVersion: false }
                Label { Layout.fillWidth: true; visible: App.updater.state === "available" && notes.entries.length === 0; wrapMode: Text.Wrap; textFormat: Text.PlainText; opacity: 0.7; color: palette.text; text: App.updater.notes; maximumLineCount: 8; elide: Text.ElideRight }
                RowLayout {
                    Button { text: qsTr("Check now"); enabled: App.updater.state !== "checking" && App.updater.state !== "downloading"; onClicked: App.updater.check() }
                    Button { text: qsTr("Download"); visible: App.updater.state === "available" && App.updater.canInstall; highlighted: true; onClicked: App.updater.download() }
                    Button { text: qsTr("Install"); visible: App.updater.state === "ready"; highlighted: true; onClicked: App.updater.install() }
                    Button { text: qsTr("Restart"); visible: App.updater.state === "installed"; highlighted: true; onClicked: App.updater.restart() }
                    Button { text: qsTr("What's new"); icon.source: "qrc:/icons/ui/news.png"; onClicked: page.openWhatsNew() }
                    Button { text: qsTr("Release page"); visible: App.updater.pageUrl !== ""; onClicked: App.openExternal(App.updater.pageUrl) }
                }
                CheckBox { text: qsTr("Check automatically"); checked: App.updater.automatic; onClicked: App.updater.automatic = checked }
            }

            Section {
                title: qsTr("Your desktop")
                subtitle: qsTr("How wallpapers get placed on this session. Detected automatically.")
                Label { text: App.environmentSummary; font.bold: true; color: palette.text; wrapMode: Text.Wrap; Layout.fillWidth: true }
                Repeater { model: App.caveats; Label { text: "• " + modelData; wrapMode: Text.Wrap; Layout.fillWidth: true; opacity: 0.75; font.pixelSize: 12; color: palette.text } }
                RowLayout {
                    Label { text: qsTr("Placement"); color: palette.text }
                    ComboBox {
                        id: placementBox
                        textRole: "text"
                        model: [{text: qsTr("Automatic"), value: ""}, {text: "Wayland layer-shell", value: "layer-shell"}, {text: "X11 desktop window", value: "x11-desktop"},
                                {text: "GNOME Shell extension", value: "gnome-extension"}, {text: "KWin script", value: "kwin-script"}]
                    }
                }
            }

            Section {
                title: qsTr("Steam")
                subtitle: qsTr("Needed for browsing and downloading Workshop wallpapers.")
                Label { text: qsTr("Web API key"); color: palette.text }
                RowLayout {
                    Layout.fillWidth: true
                    TextField { id: keyField; Layout.fillWidth: true; echoMode: showKey.checked ? TextInput.Normal : TextInput.Password; placeholderText: qsTr("32-character key") }
                    CheckBox { id: showKey; text: qsTr("Show") }
                    Button { text: qsTr("Get a key"); onClicked: App.openExternal("https://steamcommunity.com/dev/apikey") }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Label { Layout.fillWidth: true; color: palette.text; text: App.settings.steamUsername !== "" ? qsTr("Account: %1").arg(App.settings.steamUsername) : qsTr("No account signed in") }
                    Button { text: qsTr("Sign in…"); onClicked: page.openLogin() }
                }
            }

            Section {
                title: qsTr("Library")
                Label { text: qsTr("Download folder"); color: palette.text }
                RowLayout {
                    Layout.fillWidth: true
                    TextField { id: dirField; objectName: "downloadFolder"; Layout.fillWidth: true }
                    Button { text: qsTr("Browse…"); onClicked: folderDialog.open() }
                }
            }

            Section {
                title: qsTr("Playback")
                RowLayout {
                    Label { text: qsTr("Audio"); color: palette.text; Layout.preferredWidth: 120 }
                    Switch { id: audioSwitch }
                    Slider { id: volumeSlider; from: 0; to: 100; stepSize: 5; enabled: audioSwitch.checked; Layout.preferredWidth: 220 }
                    Label { text: Math.round(volumeSlider.value) + "%"; opacity: 0.6; color: palette.text }
                }
                RowLayout {
                    Label { text: qsTr("Scene FPS limit"); color: palette.text; Layout.preferredWidth: 120 }
                    SpinBox { id: fpsSpin; from: 10; to: 240; stepSize: 5 }
                }
                RowLayout {
                    Label { text: qsTr("Restore on login"); color: palette.text; Layout.preferredWidth: 120 }
                    Switch { id: restoreSwitch }
                }
            }

            Section {
                title: qsTr("Components")
                subtitle: qsTr("Image and video wallpapers need nothing else. Scenes need the renderer.")
                StatusRow { name: "wpe-wallpaper-host"; ok: App.tools.host; okText: qsTr("Found — images and video"); missingText: qsTr("Not found next to the application.") }
                StatusRow { name: "linux-wallpaperengine"; ok: App.tools.lwe; okText: qsTr("Found — Scene and Web wallpapers"); missingText: qsTr("Not found. Install it from your distro or the AUR.") }
                StatusRow {
                    name: qsTr("Wallpaper Engine assets"); ok: App.tools.lweAssets
                    okText: qsTr("Found — scenes can render"); missingText: qsTr("Not found. Install Wallpaper Engine in Steam, or download just the assets.")
                    actionText: App.downloads.assets !== undefined ? qsTr("Working…") : qsTr("Download"); onAction: App.installAssets()
                }
                StatusRow { name: "steamcmd"; ok: App.tools.steamcmd; okText: qsTr("Found — Workshop downloads"); missingText: qsTr("Not found. Install steamcmd from your distro or the AUR.") }
                StatusRow {
                    visible: page.onGnome; name: qsTr("GNOME Shell extension"); ok: App.tools.gnomeExtInstalled
                    okText: qsTr("Installed. If animated wallpapers don't show, log out and back in once."); missingText: qsTr("Required for animated wallpapers on GNOME.")
                    actionText: qsTr("Install"); onAction: App.installGnomeExtension()
                }
                StatusRow {
                    visible: page.onPlasma; name: qsTr("Plasma wallpaper plugin"); ok: App.tools.plasmaPlugin
                    okText: qsTr("Installed — video plays natively in Plasma"); missingText: qsTr("Lets video wallpapers keep your desktop icons and widgets.")
                    actionText: qsTr("Install"); onAction: App.installPlasmaPlugin()
                }
            }

            Section {
                title: qsTr("About")
                Label { Layout.fillWidth: true; wrapMode: Text.Wrap; color: palette.text; opacity: 0.8; text: qsTr("Wallpaper Engine for Linux %1. Free software under GPL-3.0-or-later. Not affiliated with Wallpaper Engine or Valve.").arg(Qt.application.version) }
                RowLayout {
                    Button { text: qsTr("Website"); onClicked: App.openExternal("https://wpe.donsb.xyz") }
                    Button { text: qsTr("Source code"); onClicked: App.openExternal("https://github.com/donskyblock/WallpaperEngine-Linux") }
                    Button { text: qsTr("Report a problem"); onClicked: App.openExternal("https://github.com/donskyblock/WallpaperEngine-Linux/issues") }
                }
            }
        }
    }

    Pane {
        id: saveBar
        visible: page.dirty
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        padding: 10; leftPadding: 24; rightPadding: 24
        background: Rectangle { color: palette.base; Rectangle { width: parent.width; height: 1; color: Qt.alpha(palette.text, 0.12) } }
        contentItem: RowLayout {
            spacing: 8
            Label { Layout.fillWidth: true; text: qsTr("You have unsaved changes."); color: palette.text }
            Button { text: qsTr("Revert"); onClicked: page.load() }
            Button { text: qsTr("Save"); highlighted: true; onClicked: page.save() }
        }
    }
}
