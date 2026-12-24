// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Window
import Wpe.Native 1.0

Rectangle {
    id: canvas
    property var document: ({})
    property url baseUrl
    property int volume: 0
    property int selectedLayer: -1
    property var externalPointer: ({})
    readonly property bool runtimeActive: visible && (!Window.window || (Window.window.visible && Window.window.visibility !== Window.Minimized))
    readonly property var scriptErrors: widgets.errors
    readonly property bool pointerEnabled: document.version >= 2 && (document.capabilities || []).indexOf("pointer") >= 0
    property bool editable: false
    readonly property alias runtime: widgets
    signal layerSelected(int index)
    signal layerResized(int index, real nw, real nh)
    signal layerMoved(int index, real nx, real ny)
    signal playbackFailed(string message)
    color: document.background || "#101820"
    clip: true
    property date now: new Date()
    Timer { interval: 1000; running: canvas.runtimeActive; repeat: true; onTriggered: canvas.now = new Date() }
    WidgetRuntime {
        id: widgets
        objectName: "widgetRuntime"
        baseUrl: canvas.baseUrl
        document: canvas.document
        active: canvas.runtimeActive
        surfaceWidth: canvas.width
        surfaceHeight: canvas.height
        onErrorsChanged: { for (const message of errors) console.log("Widget:", message) }
    }
    onExternalPointerChanged: if (externalPointer.available) widgets.setPointer(externalPointer.x, externalPointer.y, externalPointer.inside, externalPointer.pressed)
    // Observes local motion without claiming mouse presses; editor dragging remains available.
    HoverHandler {
        enabled: canvas.pointerEnabled && !canvas.externalPointer.available
        onPointChanged: widgets.setPointer(point.position.x / Math.max(1, canvas.width), point.position.y / Math.max(1, canvas.height), hovered, false)
        onHoveredChanged: widgets.setPointer(point.position.x / Math.max(1, canvas.width), point.position.y / Math.max(1, canvas.height), hovered, false)
    }
    TapHandler {
        enabled: canvas.pointerEnabled && !canvas.externalPointer.available
        acceptedButtons: Qt.LeftButton
        onPressedChanged: widgets.setPointer(point.position.x / Math.max(1, canvas.width), point.position.y / Math.max(1, canvas.height), true, pressed)
    }
    function asset(path) {
        if (!path) return ""
        return /^(file:|qrc:)/.test(path) ? path : baseUrl.toString() + path.split("/").map(encodeURIComponent).join("/")
    }
    // Alignment guides while dragging.
    function snap(start, extent, others) {
        for (const target of [0, 0.5, 1].concat(others))
            for (const anchor of [0, extent / 2, extent])
                if (Math.abs(start + anchor - target) < 0.012) return target - anchor
        return start
    }
    function edges(index, axis, size) {
        const out = []
        for (let i = 0; i < (document.layers || []).length; ++i) {
            const l = document.layers[i]
            if (i === index) continue
            const p = l[axis] || 0, e = l[size] === undefined ? 1 : l[size]
            out.push(p, p + e / 2, p + e)
        }
        return out
    }
    Repeater {
        // A count, not the array: editing a property must not rebuild (and restart) every layer.
        model: (canvas.document.layers || []).length
        delegate: Item {
            id: nativeLayer
            required property int index
            readonly property var owner: canvas
            readonly property var modelData: (canvas.document.layers || [])[index] || ({})
            readonly property var frame: widgets.frames[index] || ({})
            readonly property bool selected: canvas.editable && canvas.selectedLayer === index
            function field(key, fallback) { return frame[key] !== undefined ? frame[key] : modelData[key] !== undefined ? modelData[key] : fallback }
            property real dragX: -1
            property real dragY: -1
            property real dragW: -1
            property real dragH: -1
            readonly property string motion: modelData.animation || "none"
            property real phase: 0
            NumberAnimation on phase {
                from: 0; to: 2 * Math.PI; loops: Animation.Infinite
                duration: 4000 / Math.max(0.1, nativeLayer.modelData.animationSpeed || 1)
                running: canvas.runtimeActive && nativeLayer.motion !== "none"
            }
            visible: modelData.hidden !== true
            x: (dragX >= 0 ? dragX : field("x", 0)) * canvas.width
            y: (dragY >= 0 ? dragY : field("y", 0)) * canvas.height + (motion === "float" ? Math.sin(phase) * canvas.height * 0.012 : 0)
            width: (dragW >= 0 ? dragW : field("width", 1)) * canvas.width
            height: (dragH >= 0 ? dragH : field("height", 1)) * canvas.height
            opacity: field("opacity", 1) * (motion === "breathe" ? 0.65 + 0.35 * Math.cos(phase) : 1)
            rotation: field("rotation", 0) + (motion === "spin" ? phase * 180 / Math.PI : motion === "sway" ? Math.sin(phase) * 5 : 0)
            scale: field("scale", 1) * (motion === "pulse" ? 1 + Math.sin(phase) * 0.04 : 1)
                   * (1 + (modelData.audioReact || 0) * (widgets.audio.bass || 0) * 0.3)
            LayerContent {
                anchors.fill: parent
                clip: true
                canvas: nativeLayer.owner
                layerIndex: nativeLayer.index
                spec: nativeLayer.modelData
                frame: nativeLayer.frame
            }
            Rectangle { anchors.fill: parent; color: "transparent"; border.color: "#8b7cf6"; border.width: 2; visible: nativeLayer.selected }
            MouseArea {
                anchors.fill: parent
                enabled: canvas.editable && nativeLayer.modelData.locked !== true
                cursorShape: enabled ? Qt.SizeAllCursor : Qt.ArrowCursor
                property point grab
                property point origin
                onPressed: mouse => { canvas.layerSelected(nativeLayer.index); grab = mapToItem(canvas, mouse.x, mouse.y); origin = Qt.point(nativeLayer.field("x", 0), nativeLayer.field("y", 0)) }
                onPositionChanged: mouse => {
                    const p = mapToItem(canvas, mouse.x, mouse.y)
                    const w = nativeLayer.field("width", 1), h = nativeLayer.field("height", 1)
                    let nx = origin.x + (p.x - grab.x) / canvas.width, ny = origin.y + (p.y - grab.y) / canvas.height
                    if (!(mouse.modifiers & Qt.AltModifier)) { nx = canvas.snap(nx, w, canvas.edges(nativeLayer.index, "x", "width")); ny = canvas.snap(ny, h, canvas.edges(nativeLayer.index, "y", "height")) }
                    nativeLayer.dragX = Math.max(0, Math.min(1, nx)); nativeLayer.dragY = Math.max(0, Math.min(1, ny))
                }
                onReleased: { const nx = nativeLayer.dragX, ny = nativeLayer.dragY; nativeLayer.dragX = -1; nativeLayer.dragY = -1; if (nx >= 0) canvas.layerMoved(nativeLayer.index, nx, ny) }
            }
            Rectangle {
                visible: nativeLayer.selected && nativeLayer.modelData.locked !== true
                anchors { right: parent.right; bottom: parent.bottom }
                width: 14; height: 14; radius: 3; color: "#8b7cf6"; border.color: "white"
                MouseArea {
                    anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.SizeFDiagCursor
                    onPositionChanged: mouse => {
                        const p = mapToItem(canvas, mouse.x, mouse.y)
                        nativeLayer.dragW = Math.max(0.02, Math.min(1, p.x / canvas.width - nativeLayer.field("x", 0)))
                        nativeLayer.dragH = Math.max(0.02, Math.min(1, p.y / canvas.height - nativeLayer.field("y", 0)))
                    }
                    onReleased: { const w = nativeLayer.dragW, h = nativeLayer.dragH; nativeLayer.dragW = -1; nativeLayer.dragH = -1; if (w >= 0) canvas.layerResized(nativeLayer.index, w, h) }
                }
            }
        }
    }
}
