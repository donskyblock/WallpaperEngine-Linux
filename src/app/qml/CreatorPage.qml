// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import "qrc:/shared"
import "Elements.js" as Elements

Item {
    id: page
    property var project: blank()
    property int selected: -1
    property string savedPath: ""
    property var undoStack: []
    property var redoStack: []
    property string lastEdit: ""
    property double lastEditAt: 0
    property bool previewSound: false
    readonly property var layerData: selected >= 0 && selected < project.layers.length ? project.layers[selected] : ({})
    // Rebuilt only when the selection or its type changes, so typing keeps focus.
    readonly property string layerType: layerData.type || ""
    readonly property string layerLook: layerData.auroraLook || "Curtains"

    function blank() { return {format: "wpe-native", version: 1, title: "My wallpaper", background: "#101820", layers: []} }
    function clone(o) { return JSON.parse(JSON.stringify(o)) }
    // Every change goes through here: one undo step per action, with rapid edits of one field merged.
    function commit(next, tag) {
        const now = Date.now()
        if (!tag || tag !== lastEdit || now - lastEditAt > 800) undoStack = undoStack.concat([JSON.stringify(project)]).slice(-100)
        lastEdit = tag || ""; lastEditAt = now; redoStack = []; savedPath = ""
        project = next
    }
    function restore(from, to) {
        if (!from.length) return
        to.push(JSON.stringify(project))
        project = JSON.parse(from.pop()); savedPath = ""; lastEdit = ""
        selected = Math.min(selected, project.layers.length - 1)
        undoStack = undoStack.slice(); redoStack = redoStack.slice()
    }
    function undo() { restore(undoStack, redoStack) }
    function redo() { restore(redoStack, undoStack) }
    function replaceProject(next) { commit(next); selected = next.layers.length ? 0 : -1 }
    function setRoot(key, value) { const c = clone(project); c[key] = value; commit(c, key) }
    function update(key, value) {
        if (selected < 0) return
        const c = clone(project)
        c.layers[selected][key] = value
        commit(c, selected + key)
    }
    function setGeometry(index, values) {
        const c = clone(project)
        for (const k in values) c.layers[index][k] = values[k]
        selected = index
        commit(c)
    }
    function setCapability(name, enabled) {
        const c = clone(project)
        c.version = Math.max(c.version, 2)
        c.capabilities = (c.capabilities || []).filter(v => v !== name)
        if (enabled) c.capabilities.push(name)
        if (name === "dbus" && !enabled) delete c.dbusSources
        commit(c)
    }
    function addElement(entry, source) {
        const c = clone(project)
        if (c.layers.length >= 64) return
        c.layers.push(Elements.make(entry, source))
        if (entry.type === "widget") c.version = Math.max(c.version, 2)
        else if (["image", "video", "text", "clock"].indexOf(entry.type) < 0) c.version = 3
        commit(c)
        selected = c.layers.length - 1
    }
    function add(type, source) { addElement(Elements.all.find(e => e.type === type), source) }
    function choose(entry) {
        if (entry.asset) { assetDialog.entry = entry; assetDialog.fieldKey = ""; assetDialog.nameFilters = entry.asset; assetDialog.open() }
        else addElement(entry, "")
    }
    function duplicate() {
        if (selected < 0 || project.layers.length >= 64) return
        const c = clone(project), copy = clone(c.layers[selected])
        copy.x = Math.min(1, (copy.x || 0) + 0.02); copy.y = Math.min(1, (copy.y || 0) + 0.02)
        c.layers.splice(selected + 1, 0, copy)
        commit(c); selected++
    }
    function remove() {
        if (selected < 0) return
        const c = clone(project)
        c.layers.splice(selected, 1)
        commit(c); selected = Math.min(selected, c.layers.length - 1)
    }
    function move(delta) {
        const to = selected + delta
        if (selected < 0 || to < 0 || to >= project.layers.length) return
        const c = clone(project)
        c.layers.splice(to, 0, c.layers.splice(selected, 1)[0])
        commit(c); selected = to
    }
    function nudge(dx, dy) {
        if (selected < 0 || layerData.locked) return
        update("x", Math.max(0, Math.min(1, (layerData.x || 0) + dx)))
        update("y", Math.max(0, Math.min(1, (layerData.y || 0) + dy)))
    }
    function openProject(path) {
        const doc = App.studio.loadProject(path)
        if (!doc.format) { App.toast(App.studio.error, "error"); return false }
        replaceProject(doc)
        return true
    }
    function apply() { if (savedPath === "") save(); if (savedPath !== "") App.applyPath(savedPath) }
    function save() { savedPath = App.studio.saveProject(project) }
    function layerName(l) { const e = Elements.find(l); return l.name || (l.type === "text" ? l.text : "") || (e ? e.name : l.type) }
    function editScript() {
        if (selected < 0) return
        scriptDialog.capabilities = (project.capabilities || []).slice()
        scriptMessage.text = ""
        scriptEditor.text = layerData.script || 'function(ctx) {\n    return {text: "Hello widget", rotation: Math.sin(ctx.time) * 5};\n}'
        dbusEditor.text = JSON.stringify(project.dbusSources || [], null, 2)
        scriptDialog.open()
    }
    function reviewScript() {
        approve.code = App.studio.readScript(layerData.source)
        approve.url = layerData.source
        approve.open()
    }

    // Shortcuts only while the editor is showing and no text box has focus.
    readonly property bool typing: Window.activeFocusItem !== null && Window.activeFocusItem.hasOwnProperty("cursorPosition")
    readonly property bool keys: visible && !typing
    Shortcut { sequences: [StandardKey.Undo]; enabled: page.keys; onActivated: page.undo() }
    Shortcut { sequences: [StandardKey.Redo]; enabled: page.keys; onActivated: page.redo() }
    Shortcut { sequence: "Ctrl+D"; enabled: page.keys; onActivated: page.duplicate() }
    Shortcut { sequences: [StandardKey.Delete]; enabled: page.keys; onActivated: page.remove() }
    Shortcut { sequences: [StandardKey.Save]; enabled: page.visible; onActivated: page.save() }
    Shortcut { sequence: "Left"; enabled: page.keys; onActivated: page.nudge(-0.005, 0) }
    Shortcut { sequence: "Right"; enabled: page.keys; onActivated: page.nudge(0.005, 0) }
    Shortcut { sequence: "Up"; enabled: page.keys; onActivated: page.nudge(0, -0.005) }
    Shortcut { sequence: "Down"; enabled: page.keys; onActivated: page.nudge(0, 0.005) }

    Dialog {
        id: scriptDialog
        property var capabilities: []
        function setCapability(name, enabled) {
            const caps = capabilities.filter(c => c !== name)
            if (enabled) caps.push(name)
            capabilities = caps
        }
        modal: true; anchors.centerIn: Overlay.overlay
        width: Math.min(900, page.width + 100); height: Math.min(700, page.height + 40)
        title: qsTr("JavaScript widget")
        standardButtons: Dialog.Cancel
        contentItem: ColumnLayout {
            Label { Layout.fillWidth: true; wrapMode: Text.Wrap; text: qsTr("function(ctx) returns what to draw. ctx has time, delta, date, mouse, media, system, audio and dbus. This script is sandboxed: no files, network or commands.") }
            Flow {
                Layout.fillWidth: true; spacing: 8
                Repeater {
                    model: [["media", qsTr("Now playing")], ["system", qsTr("System stats")], ["audio", qsTr("Audio")], ["pointer", qsTr("Mouse")]]
                    CheckBox { required property var modelData; text: modelData[1]; checked: scriptDialog.capabilities.indexOf(modelData[0]) >= 0; onClicked: scriptDialog.setCapability(modelData[0], checked) }
                }
                CheckBox { id: dbusCheck; text: qsTr("D-Bus properties"); checked: scriptDialog.capabilities.indexOf("dbus") >= 0; onClicked: scriptDialog.setCapability("dbus", checked) }
            }
            ScrollView {
                Layout.fillWidth: true; Layout.fillHeight: true
                TextArea { id: scriptEditor; objectName: "scriptEditor"; font.family: "monospace"; wrapMode: TextEdit.NoWrap; selectByMouse: true }
            }
            Label { visible: dbusCheck.checked; text: qsTr("Read-only sources as JSON: [{id, bus, service, path, interface, property}]") }
            ScrollView {
                visible: dbusCheck.checked; Layout.fillWidth: true; Layout.preferredHeight: 110
                TextArea { id: dbusEditor; font.family: "monospace"; wrapMode: TextEdit.NoWrap; selectByMouse: true }
            }
            Label { id: scriptMessage; Layout.fillWidth: true; wrapMode: Text.Wrap; color: "#e05252" }
            Button {
                Layout.alignment: Qt.AlignRight; text: qsTr("Apply script"); highlighted: true
                onClicked: {
                    try {
                        const sources = dbusCheck.checked ? JSON.parse(dbusEditor.text) : []
                        if (!Array.isArray(sources)) throw new Error("D-Bus sources must be an array")
                        const copy = page.clone(page.project); copy.version = Math.max(copy.version, 2)
                        copy.layers[page.selected].script = scriptEditor.text
                        copy.capabilities = scriptDialog.capabilities
                        if (dbusCheck.checked) copy.dbusSources = sources; else delete copy.dbusSources
                        page.commit(copy); scriptDialog.close()
                    } catch (e) { scriptMessage.text = e.toString() }
                }
            }
        }
    }
    Dialog {
        id: approve
        property string code
        property string url
        modal: true; anchors.centerIn: Overlay.overlay
        width: Math.min(760, page.width); height: Math.min(620, page.height)
        title: qsTr("Allow this script to run?")
        standardButtons: Dialog.Cancel | Dialog.Ok
        onAccepted: App.studio.allowScript(url, code)
        contentItem: ColumnLayout {
            Label { Layout.fillWidth: true; wrapMode: Text.Wrap; text: qsTr("Unlike JavaScript widgets, this is a real program. It can read your files and use the network as you. Press OK only if you have read it and trust it.") }
            ScrollView { Layout.fillWidth: true; Layout.fillHeight: true; TextArea { text: approve.code; readOnly: true; font.family: "monospace"; wrapMode: TextEdit.NoWrap } }
        }
    }
    FileDialog {
        id: assetDialog
        property var entry: null
        property string fieldKey: ""
        title: qsTr("Choose a file")
        onAccepted: { if (fieldKey) page.update(fieldKey, selectedFile.toString()); else page.addElement(entry, selectedFile.toString()) }
    }
    ColorDialog {
        id: colorDialog
        property string fieldKey
        options: ColorDialog.ShowAlphaChannel
        onAccepted: { if (fieldKey === "") page.setRoot("background", String(selectedColor)); else page.update(fieldKey, String(selectedColor)) }
    }
    FileDialog {
        id: openDialog
        title: qsTr("Open a native wallpaper")
        nameFilters: ["Native wallpaper (wallpaper.json)"]
        onAccepted: page.openProject(selectedFile.toString())
    }

    ColumnLayout {
        anchors.fill: parent; anchors.margins: 12; spacing: 10

        RowLayout {
            Layout.fillWidth: true; spacing: 6
            TextField { Layout.fillWidth: true; Layout.maximumWidth: 320; text: page.project.title; font.bold: true; onTextEdited: page.setRoot("title", text) }
            ToolButton { icon.source: "qrc:/icons/ui/undo.png"; enabled: page.undoStack.length > 0; onClicked: page.undo(); ToolTip.visible: hovered; ToolTip.text: qsTr("Undo"); Accessible.name: qsTr("Undo") }
            ToolButton { icon.source: "qrc:/icons/ui/redo.png"; enabled: page.redoStack.length > 0; onClicked: page.redo(); ToolTip.visible: hovered; ToolTip.text: qsTr("Redo"); Accessible.name: qsTr("Redo") }
            Button { text: qsTr("Background colour"); onClicked: { colorDialog.fieldKey = ""; colorDialog.selectedColor = page.project.background; colorDialog.open() } }
            Item { Layout.fillWidth: true }
            Button {
                text: qsTr("Templates"); onClicked: templateMenu.open()
                Menu { id: templateMenu; y: parent.height
                    Repeater { model: Elements.templates; MenuItem { required property var modelData; text: modelData.name; onTriggered: page.replaceProject(Elements.template(modelData)) } }
                }
            }
            Button { text: qsTr("New"); onClicked: page.replaceProject(page.blank()) }
            Button { text: qsTr("Open…"); onClicked: openDialog.open() }
            Button { text: qsTr("Save"); onClicked: page.save() }
            Button { text: qsTr("Apply"); highlighted: true; icon.source: "qrc:/icons/ui/play.png"; enabled: page.project.layers.length > 0; onClicked: page.apply(); ToolTip.visible: hovered && page.savedPath === ""; ToolTip.text: qsTr("Saves to your library, then applies") }
        }

        RowLayout {
            Layout.fillWidth: true; Layout.fillHeight: true; spacing: 10

            // ---- add and arrange ----
            ColumnLayout {
                Layout.preferredWidth: 200; Layout.maximumWidth: 200; Layout.fillHeight: true
                TextField { id: search; Layout.fillWidth: true; placeholderText: qsTr("Find an element…") }
                ListView {
                    Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredHeight: 3; clip: true
                    model: Elements.all.filter(e => (e.name + " " + e.group).toLowerCase().indexOf(search.text.toLowerCase()) >= 0)
                    ScrollBar.vertical: ScrollBar {}
                    delegate: ItemDelegate {
                        required property var modelData
                        required property int index
                        width: ListView.view.width; padding: 6
                        text: modelData.name; icon.source: "qrc:/icons/ui/plus.png"; icon.width: 13; icon.height: 13
                        onClicked: page.choose(modelData)
                        ToolTip.visible: hovered; ToolTip.delay: 600; ToolTip.text: modelData.group
                    }
                }
                Label { text: qsTr("Layers, top first"); font.bold: true; Layout.topMargin: 8 }
                ListView {
                    Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredHeight: 2; clip: true
                    model: page.project.layers.length
                    ScrollBar.vertical: ScrollBar {}
                    delegate: ItemDelegate {
                        required property int index
                        readonly property int at: page.project.layers.length - 1 - index
                        readonly property var item: page.project.layers[at] || ({})
                        width: ListView.view.width; padding: 6
                        text: page.layerName(item) + (item.hidden ? qsTr(" (hidden)") : "") + (item.locked ? qsTr(" (locked)") : "")
                        highlighted: page.selected === at
                        onClicked: page.selected = at
                    }
                }
                RowLayout {
                    enabled: page.selected >= 0
                    ToolButton { icon.source: "qrc:/icons/ui/up.png"; onClicked: page.move(1); ToolTip.visible: hovered; ToolTip.text: qsTr("Bring forward"); Accessible.name: qsTr("Bring forward") }
                    ToolButton { icon.source: "qrc:/icons/ui/down.png"; onClicked: page.move(-1); ToolTip.visible: hovered; ToolTip.text: qsTr("Send back"); Accessible.name: qsTr("Send back") }
                    ToolButton { icon.source: "qrc:/icons/ui/copy.png"; onClicked: page.duplicate(); ToolTip.visible: hovered; ToolTip.text: qsTr("Duplicate"); Accessible.name: qsTr("Duplicate") }
                    ToolButton { icon.source: "qrc:/icons/ui/trash.png"; onClicked: page.remove(); ToolTip.visible: hovered; ToolTip.text: qsTr("Remove"); Accessible.name: qsTr("Remove") }
                }
            }

            // ---- preview ----
            ColumnLayout {
                Layout.fillWidth: true; Layout.fillHeight: true
                Item {
                    Layout.fillWidth: true; Layout.fillHeight: true
                    NativeCanvas {
                        id: preview
                        objectName: "nativePreview"
                        anchors.centerIn: parent
                        width: Math.min(parent.width, parent.height * 16/9); height: width * 9/16
                        document: page.project; selectedLayer: page.selected; editable: true
                        visible: page.visible
                        volume: page.previewSound ? 50 : 0
                        onLayerSelected: index => page.selected = index
                        onLayerMoved: (index, nx, ny) => page.setGeometry(index, {x: nx, y: ny})
                        onLayerResized: (index, nw, nh) => page.setGeometry(index, {width: nw, height: nh})
                    }
                    Rectangle { anchors.fill: preview; anchors.margins: -1; color: "transparent"; border.color: palette.mid }
                    Label { anchors.centerIn: preview; visible: page.project.layers.length === 0; color: "#ffffff"; opacity: 0.7; text: qsTr("Add an element or pick a template to start") }
                }
                RowLayout {
                    Label { Layout.fillWidth: true; wrapMode: Text.Wrap; opacity: 0.65; text: qsTr("Drag to move, corner to resize. Hold Alt to skip snapping.") }
                    CheckBox { text: qsTr("Preview sound"); checked: page.previewSound; onClicked: page.previewSound = checked }
                }
                Label { Layout.fillWidth: true; wrapMode: Text.Wrap; color: "#e05252"; visible: text !== ""; text: preview.scriptErrors.concat(App.studio.error ? [App.studio.error] : []).join("\n") }
                RowLayout {
                    visible: page.savedPath !== ""
                    Label { Layout.fillWidth: true; wrapMode: Text.Wrap; text: qsTr("Saved. The folder includes every file you added, including calendars, so check it before sharing.") }
                    Button { text: qsTr("Open folder"); onClicked: Qt.openUrlExternally("file://" + page.savedPath) }
                }
            }

            // ---- properties ----
            ScrollView {
                id: inspector
                Layout.preferredWidth: 250; Layout.maximumWidth: 250; Layout.fillHeight: true
                contentWidth: availableWidth; clip: true
                ColumnLayout {
                    width: inspector.availableWidth - 8; spacing: 6
                    Label { visible: page.selected < 0; Layout.fillWidth: true; wrapMode: Text.Wrap; opacity: 0.65; text: qsTr("Select a layer to change how it looks.") }
                    RowLayout {
                        visible: page.selected >= 0
                        CheckBox { text: qsTr("Hidden"); checked: page.layerData.hidden === true; onClicked: page.update("hidden", checked) }
                        CheckBox { text: qsTr("Locked"); checked: page.layerData.locked === true; onClicked: page.update("locked", checked) }
                    }
                    TextField { visible: page.selected >= 0; Layout.fillWidth: true; placeholderText: qsTr("Layer name"); text: page.layerData.name || ""; onTextEdited: page.update("name", text) }
                    Button { visible: page.layerType === "widget"; Layout.fillWidth: true; text: qsTr("Edit JavaScript…"); onClicked: page.editScript() }
                    Button { visible: page.layerType === "process"; Layout.fillWidth: true; text: qsTr("Review and allow script…"); onClicked: page.reviewScript() }
                    Repeater {
                        model: page.layerType === "" ? [] : Elements.fieldsFor({type: page.layerType, auroraLook: page.layerLook})
                        delegate: ColumnLayout {
                            id: row
                            required property var modelData
                            readonly property var f: modelData
                            readonly property bool percent: ["x", "y", "width", "height", "opacity"].indexOf(f.k) >= 0
                            readonly property var value: page.layerData[f.k] !== undefined ? page.layerData[f.k] : f.d
                            Layout.fillWidth: true; spacing: 2
                            Label { visible: !!row.f.section; text: row.f.section || ""; font.bold: true; Layout.topMargin: 10 }
                            Label { visible: !row.f.section && row.f.t !== "bool"; text: row.f.l || ""; opacity: 0.7; font.pixelSize: 12 }
                            Loader {
                                Layout.fillWidth: true
                                active: !row.f.section
                                visible: active
                                sourceComponent: ({number: numberField, text: textField, color: colorField, choice: choiceField, bool: boolField, file: fileField})[row.f.t] || null
                            }
                            Component { id: textField; TextField { text: String(row.value === undefined ? "" : row.value); onTextEdited: page.update(row.f.k, text) } }
                            Component {
                                id: numberField
                                TextField {
                                    text: String(Math.round((row.value || 0) * (row.percent ? 100 : 1) * 100) / 100)
                                    onEditingFinished: {
                                        const n = Number(text)
                                        if (!isFinite(n) || n === Number(String(Math.round((row.value || 0) * (row.percent ? 100 : 1) * 100) / 100))) return
                                        page.update(row.f.k, Math.max(row.f.min, Math.min(row.f.max, n)) / (row.percent ? 100 : 1))
                                    }
                                }
                            }
                            Component {
                                id: colorField
                                RowLayout {
                                    Button {
                                        Layout.preferredWidth: 34
                                        background: Rectangle { radius: 6; color: row.value; border.color: palette.mid }
                                        onClicked: { colorDialog.fieldKey = row.f.k; colorDialog.selectedColor = row.value; colorDialog.open() }
                                    }
                                    TextField { Layout.fillWidth: true; text: row.value; onEditingFinished: if (text !== row.value && /^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(text)) page.update(row.f.k, text) }
                                }
                            }
                            Component { id: choiceField; ComboBox { model: row.f.o; currentIndex: Math.max(0, row.f.o.indexOf(row.value)); onActivated: page.update(row.f.k, row.f.o[currentIndex]) } }
                            Component { id: boolField; CheckBox { text: row.f.l; checked: row.value === true; onClicked: page.update(row.f.k, checked) } }
                            Component {
                                id: fileField
                                RowLayout {
                                    Button { text: qsTr("Choose…"); onClicked: { assetDialog.fieldKey = row.f.k; assetDialog.nameFilters = row.f.filters; assetDialog.open() } }
                                    Label { Layout.fillWidth: true; elide: Text.ElideMiddle; text: String(row.value || "").split("/").pop() }
                                    ToolButton { visible: !!row.value && row.f.k !== "source"; icon.source: "qrc:/icons/ui/close.png"; icon.width: 14; icon.height: 14; onClicked: page.update(row.f.k, "") }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
