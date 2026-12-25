// SPDX-License-Identifier: GPL-3.0-or-later
// Space sky element: C++ runs the maths (Wpe.Native SpaceSky), two shaders draw it.
import QtQuick
import Wpe.Native

Item {
    id: space
    property var spec: ({})
    property bool running: true
    readonly property var f: sky.frame
    function set(key, fallback) { return spec[key] === undefined ? fallback : spec[key] }
    // Where you look: yaw 0 is north, -90 west (where the star sits), 180 south; pitch up from the horizon.
    readonly property real yaw: set("yaw", 163) * Math.PI / 180
    readonly property real pitch: set("pitch", 40) * Math.PI / 180
    readonly property real tanFov: Math.tan(Math.max(30, Math.min(120, set("fov", 105))) * Math.PI / 360) / Math.max(1, width / Math.max(1, height))
    readonly property vector4d camF: Qt.vector4d(Math.sin(yaw) * Math.cos(pitch), Math.sin(pitch), -Math.cos(yaw) * Math.cos(pitch), 0)
    readonly property vector4d camR: Qt.vector4d(Math.cos(yaw), 0, Math.sin(yaw), 0)
    readonly property vector4d camU: Qt.vector4d(-Math.sin(yaw) * Math.sin(pitch), Math.cos(pitch), Math.cos(yaw) * Math.sin(pitch), 0)
    readonly property real quality: Math.max(0.25, Math.min(1, set("renderScale", 75) / 100))

    SpaceSky { id: sky; config: space.spec }
    Timer { interval: 1000 / Math.max(5, Math.min(60, space.set("fps", 30))); running: space.running; repeat: true; onTriggered: sky.advance() }

    Image { id: skyImage; visible: false; asynchronous: true; source: sky.skyUrl }
    Image { id: tableImage; visible: false; source: sky.skyUrl ? sky.aurora.url : "" }
    Rectangle { anchors.fill: parent; color: "#05060c"; visible: skyImage.status !== Image.Ready }

    ShaderEffect {
        anchors.fill: parent
        visible: skyImage.status === Image.Ready && width > 0 && height > 0
        layer.enabled: true
        layer.smooth: true
        layer.textureSize: Qt.size(Math.max(1, width * space.quality), Math.max(1, height * space.quality))
        fragmentShader: "qrc:/shared/shaders/space.frag.qsb"
        property var skyMap: skyImage
        property real aspect: width / Math.max(1, height)
        property real tanFov: space.tanFov
        property real spaceShown: space.set("spaceShown", true) ? 1 : 0
        property real pixel: 2 * space.tanFov / Math.max(1, height * space.quality)
        property vector4d camR: space.camR
        property vector4d camU: space.camU
        property vector4d camF: space.camF
            property vector4d head: space.f[0] || Qt.vector4d(0, 0, 0, 0); property vector4d opts: space.f[1] || Qt.vector4d(0, 0, 0, 0)
            property vector4d style: space.f[2] || Qt.vector4d(0, 0, 0, 0); property vector4d march: space.f[3] || Qt.vector4d(0, 0, 0, 0)
            property vector4d row0: space.f[4] || Qt.vector4d(0, 0, 0, 0); property vector4d row1: space.f[5] || Qt.vector4d(0, 0, 0, 0)
            property vector4d row2: space.f[6] || Qt.vector4d(0, 0, 0, 0); property vector4d star: space.f[7] || Qt.vector4d(0, 0, 0, 0)
            property vector4d hole: space.f[8] || Qt.vector4d(0, 0, 0, 0); property vector4d holeAxis: space.f[9] || Qt.vector4d(0, 0, 0, 0)
            property vector4d normal: space.f[10] || Qt.vector4d(0, 0, 0, 0); property vector4d belt: space.f[11] || Qt.vector4d(0, 0, 0, 0)
            property vector4d flatAxis: space.f[12] || Qt.vector4d(0, 0, 0, 0); property vector4d comet0: space.f[13] || Qt.vector4d(0, 0, 0, 0)
            property vector4d comet1: space.f[14] || Qt.vector4d(0, 0, 0, 0); property vector4d away0: space.f[15] || Qt.vector4d(0, 0, 0, 0)
            property vector4d away1: space.f[16] || Qt.vector4d(0, 0, 0, 0); property vector4d met0: space.f[17] || Qt.vector4d(0, 0, 0, 0)
            property vector4d met1: space.f[18] || Qt.vector4d(0, 0, 0, 0); property vector4d tail0: space.f[19] || Qt.vector4d(0, 0, 0, 0)
            property vector4d tail1: space.f[20] || Qt.vector4d(0, 0, 0, 0); property vector4d b0: space.f[21] || Qt.vector4d(0, 0, 0, 0)
            property vector4d m0: space.f[37] || Qt.vector4d(0, 0, 0, 0); property vector4d a0: space.f[53] || Qt.vector4d(0, 0, 0, 0)
            property vector4d b1: space.f[22] || Qt.vector4d(0, 0, 0, 0); property vector4d m1: space.f[38] || Qt.vector4d(0, 0, 0, 0)
            property vector4d a1: space.f[54] || Qt.vector4d(0, 0, 0, 0); property vector4d b2: space.f[23] || Qt.vector4d(0, 0, 0, 0)
            property vector4d m2: space.f[39] || Qt.vector4d(0, 0, 0, 0); property vector4d a2: space.f[55] || Qt.vector4d(0, 0, 0, 0)
            property vector4d b3: space.f[24] || Qt.vector4d(0, 0, 0, 0); property vector4d m3: space.f[40] || Qt.vector4d(0, 0, 0, 0)
            property vector4d a3: space.f[56] || Qt.vector4d(0, 0, 0, 0); property vector4d b4: space.f[25] || Qt.vector4d(0, 0, 0, 0)
            property vector4d m4: space.f[41] || Qt.vector4d(0, 0, 0, 0); property vector4d a4: space.f[57] || Qt.vector4d(0, 0, 0, 0)
            property vector4d b5: space.f[26] || Qt.vector4d(0, 0, 0, 0); property vector4d m5: space.f[42] || Qt.vector4d(0, 0, 0, 0)
            property vector4d a5: space.f[58] || Qt.vector4d(0, 0, 0, 0); property vector4d b6: space.f[27] || Qt.vector4d(0, 0, 0, 0)
            property vector4d m6: space.f[43] || Qt.vector4d(0, 0, 0, 0); property vector4d a6: space.f[59] || Qt.vector4d(0, 0, 0, 0)
            property vector4d b7: space.f[28] || Qt.vector4d(0, 0, 0, 0); property vector4d m7: space.f[44] || Qt.vector4d(0, 0, 0, 0)
            property vector4d a7: space.f[60] || Qt.vector4d(0, 0, 0, 0); property vector4d b8: space.f[29] || Qt.vector4d(0, 0, 0, 0)
            property vector4d m8: space.f[45] || Qt.vector4d(0, 0, 0, 0); property vector4d a8: space.f[61] || Qt.vector4d(0, 0, 0, 0)
            property vector4d b9: space.f[30] || Qt.vector4d(0, 0, 0, 0); property vector4d m9: space.f[46] || Qt.vector4d(0, 0, 0, 0)
            property vector4d a9: space.f[62] || Qt.vector4d(0, 0, 0, 0); property vector4d b10: space.f[31] || Qt.vector4d(0, 0, 0, 0)
            property vector4d m10: space.f[47] || Qt.vector4d(0, 0, 0, 0); property vector4d a10: space.f[63] || Qt.vector4d(0, 0, 0, 0)
            property vector4d b11: space.f[32] || Qt.vector4d(0, 0, 0, 0); property vector4d m11: space.f[48] || Qt.vector4d(0, 0, 0, 0)
            property vector4d a11: space.f[64] || Qt.vector4d(0, 0, 0, 0); property vector4d b12: space.f[33] || Qt.vector4d(0, 0, 0, 0)
            property vector4d m12: space.f[49] || Qt.vector4d(0, 0, 0, 0); property vector4d a12: space.f[65] || Qt.vector4d(0, 0, 0, 0)
    }

    // The aurora hardly moves between frames, so it is drawn small and about 15 times a second.
    ShaderEffect {
        id: aurora
        anchors.fill: parent
        visible: space.set("auroraEnabled", true) && tableImage.status === Image.Ready && width > 0 && height > 0
        layer.enabled: true
        layer.smooth: true
        layer.textureSize: Qt.size(Math.max(1, width * space.quality * 0.6), Math.max(1, height * space.quality * 0.6))
        fragmentShader: "qrc:/shared/shaders/aurora.frag.qsb"
        property var table: tableImage
        property real aspect: width / Math.max(1, height)
        property real tanFov: space.tanFov
        property real seconds: Math.floor(sky.auroraSeconds * 15) / 15
        property real look: sky.aurora.look || 0
        property real from: sky.aurora.from || 0
        property real span: sky.aurora.span || 1
        property real peak: sky.aurora.peak || 0
        property vector4d shape: sky.aurora.shape || Qt.vector4d(0, 0, 0, 0)
        property vector4d camR: space.camR
        property vector4d camU: space.camU
        property vector4d camF: space.camF
    }
}
