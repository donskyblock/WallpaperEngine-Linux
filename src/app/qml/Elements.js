// SPDX-License-Identifier: GPL-3.0-or-later
// The element catalogue. To add an element: an entry here and a Component in LayerContent.qml.
.pragma library

var images = ["Images (*.png *.jpg *.jpeg *.webp *.gif *.apng *.bmp *.avif)"]
var videos = ["Videos (*.mp4 *.webm *.mkv *.mov *.m4v *.avi)"]
var sounds = ["Audio (*.mp3 *.ogg *.opus *.flac *.wav *.m4a)"]
var calendars = ["Calendars (*.ics)"]
var scripts = ["Scripts (*.py *.lua *.js *.mjs *.sh)"]

// field: {k: key, l: label, t: type, d: default, min, max, o: options, filters}
function num(k, l, d, min, max) { return {k: k, l: l, t: "number", d: d, min: min, max: max} }
function str(k, l, d) { return {k: k, l: l, t: "text", d: d} }
function col(k, l, d) { return {k: k, l: l, t: "color", d: d} }
function pick(k, l, d, o) { return {k: k, l: l, t: "choice", d: d, o: o} }
function flag(k, l, d) { return {k: k, l: l, t: "bool", d: d} }
function file(k, l, filters) { return {k: k, l: l, t: "file", d: "", filters: filters} }

var typography = [col("color", "Text colour", "#ffffff"), num("fontSize", "Text size", 64, 8, 512),
    str("fontFamily", "Font name", ""), file("fontFile", "Font file", ["Fonts (*.ttf *.otf)"]),
    flag("bold", "Bold", true), flag("italic", "Italic", false), num("letterSpacing", "Letter spacing", 0, -10, 80),
    pick("align", "Align", "center", ["left", "center", "right"]), pick("effect", "Text effect", "none", ["none", "shadow", "outline"])]
var box = [col("background", "Background", "#00000000"), num("radius", "Corner radius", 0, 0, 512),
    col("borderColor", "Border colour", "#ffffff"), num("borderWidth", "Border width", 0, 0, 64)]
var motion = [num("rotation", "Rotation", 0, -180, 180), pick("animation", "Animation", "none", ["none", "float", "pulse", "breathe", "sway", "spin"]),
    num("animationSpeed", "Animation speed", 1, 0.1, 10), num("audioReact", "React to bass (0 to 1)", 0, 0, 1)]

function el(type, name, group, w, h, extra, defaults, fields, text) {
    return {type: type, name: name, group: group, w: w, h: h, asset: extra, defaults: defaults || {}, fields: fields || [], typography: text === true}
}

// The space sky's settings are the original mod's, with its usual values for each aurora look.
var looks = {Curtains: [65, 61, 100, 100, 100, 100, 0, 0, 0, 0], Pillars: [70, 26, 0, 25, 50, 180, 10, 0, 0, 0], Rays: [68, 15, 0, 40, 120, 120, 0, 0, 0, 0]}
var auroraNames = [["storm", "Storm strength", 100], ["energy", "Particle energy", 100], ["twist", "Twist", 100], ["move", "Movement %", 1000],
    ["oxygen", "Oxygen %", 300], ["nitrogen", "Nitrogen %", 300], ["hydrogen", "Hydrogen %", 300], ["helium", "Helium %", 300], ["neon", "Neon %", 300], ["sodium", "Sodium %", 300]]
function auroraFields(look) {
    var usual = looks[look] || looks.Curtains
    return auroraNames.map(function (n, i) { return num((looks[look] ? look : "Curtains").toLowerCase() + "_" + n[0], n[1], usual[i], 0, n[2]) })
}
var spaceFields = [flag("spaceShown", "Space (off: plain night sky)", true), num("detail", "Detail", 6, 1, 10), num("brightness", "Brightness %", 100, 10, 300),
    num("stars", "Stars %", 100, 0, 300), num("nebulas", "Nebulas %", 100, 0, 300), num("speed", "Orbit speed %", 100, 0, 1000),
    num("sun", "Sun, degrees from overhead", 20, 0, 60), num("yaw", "Look direction (degrees)", 163, -180, 180), num("pitch", "Look up (degrees)", 40, -20, 89),
    num("fov", "Field of view", 105, 30, 120), num("renderScale", "Render resolution %", 75, 25, 100), num("fps", "Frames per second", 30, 5, 60),
    flag("auroraEnabled", "Aurora", true), pick("auroraLook", "Aurora look", "Curtains", ["Curtains", "Pillars", "Rays"])]

var all = [
    el("space", "Space sky", "Sky", 1, 1, null, {}, spaceFields),
    el("image", "Image or GIF", "Media", 1, 1, images, {}, [file("source", "File", images), pick("fit", "Fit", "fill", ["fill", "fit", "stretch", "tile"]), flag("mirror", "Mirror", false)]),
    el("video", "Video", "Media", 1, 1, videos, {}, [file("source", "File", videos), pick("fit", "Fit", "fill", ["fill", "fit", "stretch"]), num("speed", "Playback speed", 1, 0.25, 3)]),
    el("sound", "Sound", "Media", 0.2, 0.08, sounds, {}, [file("source", "File", sounds), num("level", "Level %", 100, 0, 100), flag("loop", "Loop", true)]),
    el("text", "Text", "Text and time", 0.5, 0.15, null, {text: "Your text"}, [str("text", "Text", "")], true),
    el("clock", "Digital clock", "Text and time", 0.4, 0.18, null, {text: "hh:mm", fontSize: 140}, [str("text", "Format (hh:mm:ss, dddd d MMMM)", "hh:mm")], true),
    el("clock", "Date", "Text and time", 0.45, 0.08, null, {text: "dddd d MMMM", fontSize: 48}, [str("text", "Format", "dddd d MMMM")], true),
    el("analogclock", "Analogue clock", "Text and time", 0.2, 0.35, null, {}, [col("color", "Colour", "#ffffff"), col("accent", "Second hand", "#8b7cf6")]),
    el("countdown", "Countdown", "Text and time", 0.45, 0.22, null, {text: "New Year", target: "2027-01-01T00:00:00"}, [str("text", "Label", ""), str("target", "Target (YYYY-MM-DDTHH:MM:SS)", "")], true),
    el("calendar", "Month calendar", "Calendar", 0.25, 0.42, null, {fontSize: 30, background: "#80000000", radius: 24},
        [file("source", "Events (.ics, optional)", calendars), col("accent", "Accent", "#8b7cf6"), flag("sundayFirst", "Week starts Sunday", false)], true),
    el("agenda", "Upcoming events", "Calendar", 0.35, 0.3, null, {fontSize: 30, background: "#80000000", radius: 24},
        [file("source", "Events (.ics)", calendars), num("count", "Events shown", 5, 1, 20)], true),
    el("nowplaying", "Now playing", "Live data", 0.34, 0.16, null, {fontSize: 40, background: "#99000000", radius: 24},
        [flag("showArt", "Album art", true), col("accent", "Progress colour", "#8b7cf6")], true),
    el("visualizer", "Audio visualiser", "Live data", 0.8, 0.25, null, {}, [pick("look", "Style", "bars", ["bars", "mirror", "wave", "radial"]),
        num("count", "Bars", 32, 4, 64), col("color", "First colour", "#ffffff"), col("accent", "Last colour", "#8b7cf6"), num("radius", "Rounded (0 = square)", 1, 0, 1)]),
    el("meter", "System meter", "Live data", 0.18, 0.18, null, {fontSize: 32}, [pick("metric", "Shows", "cpu", ["cpu", "memory", "disk", "battery", "download", "upload"]),
        pick("look", "Style", "bar", ["bar", "ring"]), str("text", "Label", ""), col("accent", "Fill", "#8b7cf6")], true),
    el("shape", "Rectangle", "Shapes and effects", 0.3, 0.2, null, {background: "#8b7cf6", radius: 24},
        [pick("look", "Style", "solid", ["solid", "gradient", "ellipse"]), col("accent", "Gradient end", "#00000000")]),
    el("shape", "Gradient overlay", "Shapes and effects", 1, 1, null, {look: "gradient", background: "#00000000", accent: "#cc000000"},
        [pick("look", "Style", "gradient", ["solid", "gradient", "ellipse"]), col("accent", "Gradient end", "#cc000000")]),
    el("particles", "Particles", "Shapes and effects", 1, 1, null, {}, [pick("look", "Style", "snow", ["snow", "rain", "bubbles"]),
        num("count", "Amount", 60, 1, 150), num("speed", "Speed", 1, 0.1, 5), col("color", "Colour", "#ffffff")]),
    el("widget", "JavaScript widget", "Code", 0.4, 0.2, null, {script: "function(ctx) {\n    return {text: \"CPU \" + Math.round((ctx.system.cpu || 0) * 100) + \"%\", background: \"#243449\", radius: 24};\n}"}, [], true),
    el("process", "Python, Lua, Node or shell", "Code", 0.4, 0.2, scripts, {fontSize: 40}, [file("source", "Script", scripts)], true)
]

function find(layer) {
    for (var i = 0; i < all.length; ++i) if (all[i].type === layer.type) return all[i]
    return null
}
function fieldsFor(layer) {
    var e = find(layer)
    if (!e) return []
    var out = [{section: e.name}].concat(e.fields)
    if (e.type === "space") out = out.concat([{section: "Aurora gases"}], auroraFields(layer.auroraLook || "Curtains"))
    if (e.typography) out = out.concat([{section: "Text"}], typography)
    if (e.type !== "shape") out = out.concat([{section: "Box"}], box)
    else out = out.concat([{section: "Box"}, box[0], box[1], box[2], box[3]])
    return out.concat([{section: "Position"}, num("x", "X %", 0, 0, 100), num("y", "Y %", 0, 0, 100), num("width", "Width %", 1, 1, 100),
        num("height", "Height %", 1, 1, 100), num("opacity", "Opacity %", 1, 0, 100), {section: "Motion"}], motion)
}
function make(e, source) {
    var layer = {type: e.type, x: +((1 - e.w) / 2).toFixed(3), y: +((1 - e.h) / 2).toFixed(3), width: e.w, height: e.h, opacity: 1,
                 color: "#ffffff", fontSize: 64, source: source || ""}
    for (var k in e.defaults) layer[k] = e.defaults[k]
    return layer
}
function entry(name) { for (var i = 0; i < all.length; ++i) if (all[i].name === name) return all[i]; return null }

var templates = [
    {name: "Deep space", background: "#05060c", items: [["Space sky", {}]]},
    {name: "Calm clock", background: "#14151f", items: [["Digital clock", {y: 0.34}], ["Date", {y: 0.54}], ["Particles", {count: 30, opacity: 0.4}]]},
    {name: "Music desk", background: "#0f1020", items: [["Audio visualiser", {x: 0.1, y: 0.68}], ["Now playing", {x: 0.33, y: 0.4}], ["Digital clock", {y: 0.1}]]},
    {name: "Dashboard", background: "#181a22", items: [["Digital clock", {x: 0.05, y: 0.08}], ["Month calendar", {x: 0.7, y: 0.08}],
        ["System meter", {x: 0.05, y: 0.72, look: "ring"}], ["System meter", {x: 0.25, y: 0.72, look: "ring", metric: "memory"}],
        ["System meter", {x: 0.45, y: 0.72, look: "ring", metric: "disk"}], ["Now playing", {x: 0.62, y: 0.73}]]}
]
function template(t) {
    return {format: "wpe-native", version: 3, title: t.name, background: t.background, layers: t.items.map(function (i) {
        var layer = make(entry(i[0]))
        for (var k in i[1]) layer[k] = i[1][k]
        return layer
    })}
}
