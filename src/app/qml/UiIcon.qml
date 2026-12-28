// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl

// One of the icons in data/icons, tinted with the text colour.
IconImage {
    property string glyph
    property real size: 18
    source: "qrc:/icons/ui/" + glyph + ".png"
    sourceSize: Qt.size(size, size)
    color: palette.text
}
