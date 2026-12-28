// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls.impl
import QtQuick.Templates as T

T.ComboBox {
    id: control
    implicitWidth: Math.max(130, implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: 34
    leftPadding: 12; rightPadding: 32
    implicitContentWidthPolicy: T.ComboBox.WidestTextWhenCompleted
    opacity: enabled ? 1 : 0.45
    delegate: MenuItem {
        required property var model
        required property int index
        width: ListView.view.width
        text: model[control.textRole] ?? model.modelData ?? ""
        highlighted: control.highlightedIndex === index
        font.bold: control.currentIndex === index
    }
    indicator: IconImage { x: control.width - width - 10; y: (control.height - height) / 2; source: "qrc:/icons/ui/down.png"; sourceSize: Qt.size(14, 14); color: control.palette.text; opacity: 0.7 }
    contentItem: Text { text: control.displayText; font: control.font; color: control.palette.buttonText; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight }
    background: Rectangle {
        radius: 8
        color: Qt.tint(control.palette.button, Qt.alpha(control.palette.text, control.down || control.hovered ? 0.09 : 0))
        border.width: control.visualFocus ? 2 : 1; border.color: control.visualFocus ? control.palette.highlight : Qt.alpha(control.palette.text, 0.10)
    }
    popup: T.Popup {
        y: control.height + 4; width: Math.max(control.width, 120); height: Math.min(contentItem.implicitHeight + 10, 340); padding: 5; margins: 6
        contentItem: ListView { clip: true; implicitHeight: contentHeight; model: control.delegateModel; currentIndex: control.highlightedIndex; T.ScrollBar.vertical: ScrollBar {} }
        background: Rectangle { radius: 10; color: control.palette.base; border.color: Qt.alpha(control.palette.text, 0.18) }
    }
}
