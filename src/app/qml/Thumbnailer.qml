// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import "qrc:/shared"

// Draws a thumbnail for each video and native wallpaper that came without one, one at a time.
// It has to be in the scene to render, so Main.qml keeps it under an opaque cover.
Item {
    id: root
    property bool running: false
    property var queue: []
    property var job: null
    property var tried: ({})
    property bool saved: false
    width: 640; height: 360

    function scan() {
        if (!running) return
        queue = App.missingThumbnails().filter(i => !tried[i.id]).map(i => {
            // Scripts never run just to make a picture.
            i.document.layers = i.document.layers.filter(l => l.type !== "process" && l.type !== "sound")
            return i
        })
        if (!job) next()
    }
    function next() {
        timer.stop()
        job = null
        if (running && queue.length) {
            const item = queue[0]
            queue = queue.slice(1); tried[item.id] = true; job = item
            // The space sky bakes its background first, and videos need a moment to decode.
            timer.interval = item.document.layers.some(l => l.type === "space") ? 7000 : 1800
            timer.start()
        } else if (saved) { saved = false; App.refreshLibrary() }
    }
    onRunningChanged: if (running) scan(); else { queue = []; if (job) tried[job.id] = false; next() }
    Component.onCompleted: scan()
    Connections { target: App; function onLibraryChanged() { root.scan() } }
    Loader {
        id: stage
        anchors.fill: parent
        active: root.job !== null
        sourceComponent: NativeCanvas { document: root.job.document; baseUrl: root.job.baseUrl; volume: 0 }
    }
    Timer {
        id: timer
        onTriggered: {
            const id = root.job.id
            const ok = stage.item && stage.item.grabToImage(result => { if (result.saveToFile(App.thumbnailFile(id))) root.saved = true; Qt.callLater(root.next) }, Qt.size(640, 360))
            if (!ok) root.next()
        }
    }
}
