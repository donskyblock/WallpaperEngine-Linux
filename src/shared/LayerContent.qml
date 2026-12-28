// SPDX-License-Identifier: GPL-3.0-or-later
// What one layer draws. NativeCanvas owns placement; this owns appearance.
import QtQuick
import QtMultimedia

Item {
    id: content
    property var canvas
    property int layerIndex: 0
    property var spec: ({})
    property var frame: ({})
    readonly property string type: spec.type || ""
    readonly property real unit: canvas.height / 1080
    readonly property var runtime: canvas.runtime
    function field(key, fallback) { return frame[key] !== undefined ? frame[key] : spec[key] !== undefined ? spec[key] : fallback }
    readonly property color ink: field("color", "#ffffff")
    readonly property color accent: field("accent", "#8b7cf6")
    readonly property real size: field("fontSize", 64) * unit

    FontLoader { id: customFont; source: content.spec.fontFile ? content.canvas.asset(content.spec.fontFile) : "" }

    component Label2: Text {
        textFormat: Text.PlainText
        color: content.ink
        font.family: customFont.status === FontLoader.Ready ? customFont.name : (content.spec.fontFamily || Qt.application.font.family)
        font.pixelSize: Math.max(1, content.size)
        font.bold: content.field("bold", true)
        font.italic: content.field("italic", false)
        font.letterSpacing: content.field("letterSpacing", 0) * content.unit
        style: content.spec.effect === "outline" ? Text.Outline : content.spec.effect === "shadow" ? Text.Raised : Text.Normal
        styleColor: "#b0000000"
        horizontalAlignment: content.spec.align === "left" ? Text.AlignLeft : content.spec.align === "right" ? Text.AlignRight : Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    Rectangle {
        anchors.fill: parent
        visible: content.type !== "shape"
        color: content.field("background", "transparent")
        radius: content.field("radius", 0) * content.unit
        border.color: content.field("borderColor", "#ffffff")
        border.width: content.field("borderWidth", 0) * content.unit
    }

    Loader {
        anchors.fill: parent
        sourceComponent: ({image: image, video: video, text: text, clock: text, widget: widget, shape: shape, analogclock: analog,
                           countdown: countdown, calendar: calendar, agenda: agenda, nowplaying: playing, visualizer: visualizer,
                           meter: meter, particles: particles, sound: sound, process: process, space: space})[content.type] || null
    }

    Component { id: space; SpaceSky { spec: content.spec; running: content.canvas.runtimeActive } }
    Component {
        id: image
        Item {
            readonly property url imageSource: content.canvas.asset(content.spec.source)
            readonly property bool animated: /\.(gif|webp|apng)$/i.test(imageSource.toString())
            readonly property int fill: content.spec.fit === "fit" ? Image.PreserveAspectFit : content.spec.fit === "stretch" ? Image.Stretch : content.spec.fit === "tile" ? Image.Tile : Image.PreserveAspectCrop
            Image {
                anchors.fill: parent; visible: !parent.animated; source: visible ? parent.imageSource : ""; fillMode: parent.fill; mirror: content.spec.mirror || false
                onStatusChanged: if (status === Image.Error) content.canvas.playbackFailed("Cannot load image: " + source)
            }
            AnimatedImage {
                anchors.fill: parent; visible: parent.animated; source: visible ? parent.imageSource : ""; fillMode: parent.fill; mirror: content.spec.mirror || false
                playing: content.canvas.runtimeActive
                onStatusChanged: if (status === Image.Error) content.canvas.playbackFailed("Cannot load image: " + source)
            }
        }
    }
    Component {
        id: video
        Item {
            MediaPlayer {
                id: player
                source: content.canvas.asset(content.spec.source)
                loops: MediaPlayer.Infinite
                playbackRate: content.field("speed", 1)
                videoOutput: output
                audioOutput: AudioOutput { volume: content.canvas.volume / 100; muted: content.canvas.volume === 0 }
                Component.onCompleted: if (content.canvas.runtimeActive) play()
                onSourceChanged: if (content.canvas.runtimeActive) play()
                onErrorOccurred: (error, message) => content.canvas.playbackFailed(message)
            }
            Connections { target: content.canvas; function onRuntimeActiveChanged() { if (content.canvas.runtimeActive) player.play(); else player.pause() } }
            VideoOutput { id: output; anchors.fill: parent; fillMode: content.spec.fit === "fit" ? VideoOutput.PreserveAspectFit : content.spec.fit === "stretch" ? VideoOutput.Stretch : VideoOutput.PreserveAspectCrop }
        }
    }
    Component {
        id: sound
        Item {
            MediaPlayer {
                id: player
                source: content.canvas.asset(content.spec.source)
                loops: content.field("loop", true) ? MediaPlayer.Infinite : 1
                // Silent unless wallpaper audio is turned on in Settings.
                audioOutput: AudioOutput { volume: content.canvas.volume / 100 * content.field("level", 100) / 100; muted: content.canvas.volume === 0 }
                Component.onCompleted: if (content.canvas.runtimeActive) play()
                onSourceChanged: if (content.canvas.runtimeActive) play()
            }
            Connections { target: content.canvas; function onRuntimeActiveChanged() { if (content.canvas.runtimeActive) player.play(); else player.pause() } }
            Label2 { anchors.fill: parent; visible: content.canvas.editable; text: "♪ " + qsTr("Sound"); font.pixelSize: 32 * content.unit }
        }
    }
    Component {
        id: text
        Label2 {
            text: content.type === "clock" && content.frame.text === undefined ? Qt.formatDateTime(content.canvas.now, content.spec.text || "hh:mm") : content.field("text", "")
            wrapMode: Text.Wrap
        }
    }
    Component {
        id: countdown
        Label2 {
            readonly property real remaining: Math.max(0, Math.floor((new Date((content.spec.target || "2027-01-01T00:00:00")).getTime() - content.canvas.now.getTime()) / 1000))
            function two(n) { return (n < 10 ? "0" : "") + n }
            text: (content.spec.text ? content.spec.text + "\n" : "") + Math.floor(remaining / 86400) + "d " + two(Math.floor(remaining / 3600) % 24) + ":" + two(Math.floor(remaining / 60) % 60) + ":" + two(remaining % 60)
        }
    }
    Component {
        id: analog
        Item {
            id: dial
            readonly property real r: Math.min(width, height) / 2
            Rectangle { anchors.centerIn: parent; width: dial.r * 2; height: width; radius: dial.r; color: "transparent"; border.color: content.ink; border.width: Math.max(1, dial.r * 0.03) }
            Repeater {
                model: 12
                Item {
                    required property int index
                    anchors.centerIn: parent; rotation: index * 30
                    Rectangle { x: -width / 2; y: -dial.r * 0.9; width: dial.r * 0.02; height: dial.r * 0.09; color: content.ink }
                }
            }
            Repeater {
                model: [{len: 0.5, w: 0.06, hand: 0}, {len: 0.75, w: 0.04, hand: 1}, {len: 0.82, w: 0.015, hand: 2}]
                Item {
                    required property var modelData
                    anchors.centerIn: parent
                    rotation: { const d = content.canvas.now; return modelData.hand === 0 ? (d.getHours() % 12) * 30 + d.getMinutes() / 2 : modelData.hand === 1 ? d.getMinutes() * 6 : d.getSeconds() * 6 }
                    Rectangle { x: -width / 2; y: -height; width: dial.r * modelData.w; height: dial.r * modelData.len; radius: width / 2; color: modelData.hand === 2 ? content.accent : content.ink }
                }
            }
        }
    }
    Component {
        id: calendar
        Item {
            id: month
            readonly property date today: content.canvas.now
            readonly property int firstDay: content.spec.sundayFirst ? 0 : 1
            readonly property int offset: (new Date(today.getFullYear(), today.getMonth(), 1).getDay() - firstDay + 7) % 7
            readonly property int days: new Date(today.getFullYear(), today.getMonth() + 1, 0).getDate()
            readonly property var events: (content.runtime.calendars[content.layerIndex] || []).map(e => e.date)
            readonly property real cw: width / 7
            readonly property real ch: height / 8
            Label2 { width: parent.width; height: month.ch; text: Qt.formatDate(month.today, "MMMM yyyy") }
            Repeater {
                model: 7
                Label2 { required property int index; x: index * month.cw; y: month.ch; width: month.cw; height: month.ch; opacity: 0.6; font.pixelSize: content.size * 0.7
                         text: Qt.locale().dayName((index + month.firstDay) % 7, Locale.NarrowFormat) }
            }
            Repeater {
                model: month.days
                Item {
                    id: cell
                    required property int index
                    readonly property bool isToday: index + 1 === month.today.getDate()
                    x: (index + month.offset) % 7 * month.cw; y: (2 + Math.floor((index + month.offset) / 7)) * month.ch; width: month.cw; height: month.ch
                    Rectangle { anchors.centerIn: parent; width: Math.min(parent.width, parent.height) * 0.92; height: width; radius: width / 2; color: content.accent; visible: cell.isToday }
                    Label2 { anchors.fill: parent; text: cell.index + 1; font.pixelSize: content.size * 0.75 }
                    Rectangle {
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
                        width: 5 * content.unit; height: width; radius: width / 2; color: content.accent
                        visible: month.events.indexOf(Qt.formatDate(new Date(month.today.getFullYear(), month.today.getMonth(), cell.index + 1), "yyyy-MM-dd")) >= 0
                    }
                }
            }
        }
    }
    Component {
        id: agenda
        Column {
            readonly property var events: content.runtime.calendars[content.layerIndex] || []
            spacing: 8 * content.unit
            padding: 12 * content.unit
            Label2 { visible: parent.events.length === 0; width: parent.width - 2 * parent.padding; opacity: 0.6; text: content.spec.source ? qsTr("Nothing coming up") : qsTr("Choose an .ics file") }
            Repeater {
                model: parent.events.slice(0, content.field("count", 5))
                Label2 {
                    required property var modelData
                    width: content.width - 24 * content.unit
                    horizontalAlignment: Text.AlignLeft
                    text: Qt.formatDate(new Date(modelData.date + "T12:00:00"), "ddd d MMM") + (modelData.time ? " " + modelData.time : "") + "   " + modelData.title
                }
            }
        }
    }
    Component {
        id: playing
        Item {
            id: np
            readonly property var media: content.runtime.media
            readonly property bool art: content.field("showArt", true) && !!media.artUrl && /^(file|https):/.test(media.artUrl)
            readonly property real pad: height * 0.1
            Image { id: cover; visible: np.art; source: np.art ? np.media.artUrl : ""; x: np.pad; y: np.pad; width: height; height: np.height - 2 * np.pad; fillMode: Image.PreserveAspectCrop; asynchronous: true }
            Column {
                anchors { left: np.art ? cover.right : parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: np.pad }
                spacing: 6 * content.unit
                Label2 { width: parent.width; horizontalAlignment: Text.AlignLeft; text: np.media.title || qsTr("Nothing playing") }
                Label2 { width: parent.width; horizontalAlignment: Text.AlignLeft; opacity: 0.7; font.pixelSize: content.size * 0.65; text: np.media.artist || ""; visible: text !== "" }
                Rectangle {
                    width: parent.width; height: 6 * content.unit; radius: height / 2; color: "#40ffffff"; visible: np.media.duration > 0
                    Rectangle { width: parent.width * Math.min(1, (np.media.position || 0) / (np.media.duration || 1)); height: parent.height; radius: parent.radius; color: content.accent }
                }
            }
        }
    }
    Component {
        id: visualizer
        Item {
            id: viz
            readonly property var bands: content.runtime.audio.bands || []
            readonly property int count: Math.max(4, Math.min(64, content.field("count", 32)))
            readonly property string look: content.spec.look || "bars"
            function value(i) { return bands[Math.floor(i * bands.length / count)] || 0 }
            Repeater {
                model: viz.look === "wave" ? 0 : viz.count
                Item {
                    id: bar
                    required property int index
                    readonly property bool radial: viz.look === "radial"
                    readonly property real level: viz.value(index)
                    anchors.fill: parent
                    rotation: radial ? index * 360 / viz.count : 0
                    Rectangle {
                        readonly property real slot: bar.radial ? Math.min(viz.width, viz.height) * 1.6 / viz.count : viz.width / viz.count
                        width: slot * 0.65
                        height: Math.max(2, bar.level * (bar.radial ? Math.min(viz.width, viz.height) * 0.22 : viz.height))
                        radius: width / 2 * (content.field("radius", 1) > 0 ? 1 : 0)
                        x: bar.radial ? viz.width / 2 - width / 2 : bar.index * slot
                        y: bar.radial ? viz.height / 2 - Math.min(viz.width, viz.height) * 0.26 - height : viz.look === "mirror" ? (viz.height - height) / 2 : viz.height - height
                        color: Qt.tint(content.ink, Qt.alpha(content.accent, bar.index / viz.count))
                    }
                }
            }
            Canvas {
                anchors.fill: parent
                visible: viz.look === "wave"
                property var values: viz.bands
                onValuesChanged: if (visible) requestPaint()
                onPaint: {
                    const c = getContext("2d"); c.reset(); c.strokeStyle = content.ink; c.lineWidth = Math.max(1, 5 * content.unit); c.lineJoin = "round"
                    c.beginPath()
                    for (let i = 0; i < viz.count; ++i) { const px = i * width / (viz.count - 1), py = height - viz.value(i) * height * 0.95 - c.lineWidth; if (i) c.lineTo(px, py); else c.moveTo(px, py) }
                    c.stroke()
                }
            }
            Label2 { anchors.fill: parent; visible: content.canvas.editable && !content.runtime.audio.available; opacity: 0.6; font.pixelSize: 28 * content.unit; text: qsTr("Visualizer (needs parec)") }
        }
    }
    Component {
        id: meter
        Item {
            id: gauge
            readonly property string metric: content.spec.metric || "cpu"
            readonly property var raw: content.runtime.system[metric]
            readonly property bool rate: metric === "download" || metric === "upload"
            readonly property real ratio: raw === undefined ? 0 : rate ? Math.min(1, raw / 12500000) : raw
            readonly property string reading: raw === undefined ? "n/a" : rate ? (raw / 1048576).toFixed(1) + " MB/s" : Math.round(raw * 100) + "%"
            readonly property string caption: content.spec.text || ({cpu: "CPU", memory: "Memory", disk: "Disk", battery: "Battery", download: "Download", upload: "Upload"})[metric]
            readonly property bool ring: content.spec.look === "ring"
            Label2 { anchors.fill: parent; anchors.bottomMargin: gauge.ring ? 0 : parent.height * 0.3; text: gauge.caption + (gauge.ring ? "\n" : "  ") + gauge.reading }
            Rectangle {
                visible: !gauge.ring
                x: parent.width * 0.05; y: parent.height * 0.72; width: parent.width * 0.9; height: parent.height * 0.14; radius: height / 2; color: "#40ffffff"
                Rectangle { width: parent.width * gauge.ratio; height: parent.height; radius: height / 2; color: content.accent }
            }
            Canvas {
                anchors.fill: parent; visible: gauge.ring
                property real value: gauge.ratio
                onValueChanged: requestPaint()
                onPaint: {
                    const c = getContext("2d"); c.reset(); const r = Math.min(width, height) / 2 * 0.9; c.lineWidth = r * 0.12; c.lineCap = "round"
                    c.strokeStyle = "#40ffffff"; c.beginPath(); c.arc(width / 2, height / 2, r, 0, 2 * Math.PI); c.stroke()
                    c.strokeStyle = content.accent; c.beginPath(); c.arc(width / 2, height / 2, r, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * value); c.stroke()
                }
            }
        }
    }
    Component {
        id: particles
        Item {
            id: sky
            clip: true
            readonly property bool rain: content.spec.look === "rain"
            readonly property bool rising: content.spec.look === "bubbles"
            Repeater {
                model: Math.max(1, Math.min(150, content.field("count", 60)))
                Rectangle {
                    id: dot
                    required property int index
                    readonly property real seed: (Math.sin(index * 91.7) * 43758.5453) % 1
                    readonly property real a: Math.abs(seed)
                    readonly property real b: Math.abs((seed * 17.3) % 1)
                    width: (3 + b * 7) * content.unit * (sky.rain ? 0.4 : 1); height: sky.rain ? width * 10 : width; radius: width / 2
                    x: a * sky.width; color: content.ink; opacity: 0.3 + b * 0.6
                    // Each one starts part of the way down, so they fill the screen from the first frame. Bigger ones are nearer, so faster.
                    readonly property real start: Math.abs((seed * 131.9) % 1)
                    property real travel: 0
                    readonly property real passed: (travel + start) % 1
                    y: -height + (sky.rising ? 1 - passed : passed) * (sky.height + 2 * height)
                    NumberAnimation on travel {
                        from: 0; to: 1
                        duration: (sky.rain ? 900 : 9000) * (2 - dot.b) / Math.max(0.1, content.field("speed", 1))
                        loops: Animation.Infinite; running: content.canvas.runtimeActive
                    }
                }
            }
        }
    }
    Component {
        id: shape
        Rectangle {
            readonly property bool gradientOn: content.spec.look === "gradient"
            color: content.field("background", "#8b7cf6")
            radius: content.spec.look === "ellipse" ? Math.min(width, height) / 2 : content.field("radius", 0) * content.unit
            border.color: content.field("borderColor", "#ffffff")
            border.width: content.field("borderWidth", 0) * content.unit
            gradient: gradientOn ? fade : null
            Gradient { id: fade
                GradientStop { position: 0; color: content.field("background", "#8b7cf6") }
                GradientStop { position: 1; color: content.field("accent", "#00000000") }
            }
        }
    }
    Component {
        id: process
        Item {
            readonly property var result: content.runtime.processes[content.layerIndex] || ({})
            readonly property var out: result.output || ({})
            Rectangle { anchors.fill: parent; color: typeof parent.out.background === "string" ? parent.out.background : "transparent" }
            Label2 {
                anchors.fill: parent; wrapMode: Text.Wrap
                color: typeof parent.out.color === "string" ? parent.out.color : content.ink
                text: parent.result.status || (parent.out.text !== undefined ? String(parent.out.text) : "")
                font.pixelSize: parent.result.status ? 28 * content.unit : Math.max(1, content.size)
            }
        }
    }
    Component {
        id: widget
        Item {
            Label2 { anchors.fill: parent; text: content.field("text", ""); wrapMode: Text.Wrap; font.pixelSize: content.field("fontSize", 48) * content.unit; font.bold: false }
            Repeater {
                model: content.frame.elements || []
                delegate: Rectangle {
                    id: primitive
                    required property var modelData
                    x: (modelData.x || 0) * content.width
                    y: (modelData.y || 0) * content.height
                    width: (modelData.width === undefined ? 1 : modelData.width) * content.width
                    height: (modelData.height === undefined ? 1 : modelData.height) * content.height
                    opacity: modelData.opacity === undefined ? 1 : modelData.opacity
                    rotation: modelData.rotation || 0
                    color: modelData.type === "text" ? (modelData.background || "transparent") : (modelData.background || modelData.color || "white")
                    radius: (modelData.radius || 0) * content.unit
                    Text {
                        anchors.fill: parent
                        visible: primitive.modelData.type === "text"
                        text: primitive.modelData.text || ""
                        textFormat: Text.PlainText
                        color: primitive.modelData.color || "white"
                        font.pixelSize: (primitive.modelData.fontSize || 48) * content.unit
                        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; wrapMode: Text.Wrap
                    }
                }
            }
        }
    }
}
