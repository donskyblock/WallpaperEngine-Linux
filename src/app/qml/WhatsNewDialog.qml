// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Dialog {
    id: dlg
    property bool all: false
    function show(everything) { all = everything; scroll.ScrollBar.vertical.position = 0; open() }
    modal: true
    anchors.centerIn: Overlay.overlay
    width: Math.min(620, parent ? parent.width - 80 : 620); height: Math.min(620, parent ? parent.height - 80 : 620)
    title: all ? qsTr("What's new") : qsTr("What's new in %1").arg(Qt.application.version)
    onClosed: App.dismissWhatsNew()
    contentItem: ColumnLayout {
        spacing: 14
        ScrollView {
            id: scroll
            Layout.fillWidth: true; Layout.fillHeight: true; contentWidth: availableWidth; clip: true
            ChangeList { width: scroll.availableWidth - 14; entries: dlg.all ? App.changelog : App.changelog.slice(0, 1); showVersion: dlg.all }
        }
        RowLayout {
            Button { text: qsTr("Read on the website"); flat: true; icon.source: "qrc:/icons/ui/external.png"; onClicked: App.openExternal("https://wpe.donsb.xyz/changelog") }
            Item { Layout.fillWidth: true }
            Button { text: dlg.all ? qsTr("Close") : qsTr("Got it"); highlighted: true; onClicked: dlg.close() }
        }
    }
}
