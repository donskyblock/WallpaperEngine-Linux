// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls

Control {
    id: card
    property string title
    property url preview
    property string kind
    property string caption
    property bool active: false
    property bool badgeOk: false
    property string badgeText: ""
    property bool selected: false
    property string hoverHint: ""
    property bool hasMenu: false
    property real progress: -1 // 0–1 while downloading
    signal clicked()
    signal menuRequested(Item at)

    hoverEnabled: true
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: title
    Accessible.onPressAction: clicked()
    Keys.onReturnPressed: clicked()
    Keys.onSpacePressed: clicked()
    Keys.onMenuPressed: if (hasMenu) menuRequested(menuButton)
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: card.clicked() }
    TapHandler { enabled: card.hasMenu; acceptedButtons: Qt.RightButton; onTapped: card.menuRequested(menuButton) }

    contentItem: Item {
        Item {
            id: thumb
            width: parent.width; height: Math.round(width * 9 / 16)
            clip: true
            Rectangle { anchors.fill: parent; color: card.palette.base }
            UiIcon { anchors.centerIn: parent; visible: image.status !== Image.Ready; glyph: "library"; size: 30; opacity: 0.25 }
            Image {
                id: image
                anchors.fill: parent
                source: card.preview
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 520
                opacity: status === Image.Ready ? 1 : 0
                scale: hover.hovered ? 1.03 : 1
                Behavior on opacity { NumberAnimation { duration: 180 } }
                Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            }
            Rectangle {
                anchors.fill: parent
                visible: opacity > 0; opacity: card.hoverHint !== "" && (hover.hovered || card.activeFocus) ? 1 : 0
                color: "#66000000"
                Behavior on opacity { NumberAnimation { duration: 120 } }
                Label { anchors.centerIn: parent; text: card.hoverHint; color: "white"; font.bold: true; font.pixelSize: 14 }
            }
            TypeBadge { visible: kind !== "" && card.progress < 0; anchors { left: parent.left; bottom: parent.bottom; margins: 9 } kind: card.kind }
            Rectangle {
                visible: card.badgeText !== "" && !(card.hasMenu && hover.hovered)
                anchors { right: parent.right; top: parent.top; margins: 9 }
                height: 20; width: badgeLabel.implicitWidth + 16; radius: 10
                color: card.badgeOk ? "#15803d" : Qt.darker(card.palette.highlight, 1.4)
                Label { id: badgeLabel; anchors.centerIn: parent; text: card.badgeText; color: "white"; font.pixelSize: 11; font.bold: true }
            }
            Rectangle {
                id: menuButton
                visible: card.hasMenu && hover.hovered
                anchors { right: parent.right; top: parent.top; margins: 7 }
                width: 28; height: 28; radius: 8; color: menuHover.hovered ? "#e6000000" : "#99000000"
                UiIcon { anchors.centerIn: parent; glyph: "more"; size: 16; color: "white" }
                HoverHandler { id: menuHover }
                // Takes the press, so the card underneath is not applied.
                MouseArea { anchors.fill: parent; onClicked: card.menuRequested(menuButton) }
                Accessible.role: Accessible.Button; Accessible.name: qsTr("More")
            }
            ProgressBar { visible: card.progress >= 0; anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 10 } value: card.progress }
            // Rounds the picture by covering its corners in the page colour (item clipping is rectangular).
            Rectangle { anchors.fill: parent; anchors.margins: -6; radius: 17; color: "transparent"; border.width: 6; border.color: card.palette.window }
            Rectangle {
                readonly property bool on: card.active || card.selected || card.activeFocus
                anchors.fill: parent; radius: 11; color: "transparent"
                border.width: on ? 3 : 1; border.color: on ? card.palette.highlight : Qt.alpha(card.palette.text, hover.hovered ? 0.35 : 0.13)
            }
        }
        Column {
            anchors { left: parent.left; right: parent.right; top: thumb.bottom; topMargin: 8; leftMargin: 3; rightMargin: 3 }
            spacing: 1
            Label { width: parent.width; text: card.title; elide: Text.ElideRight; font.bold: true; color: card.palette.text }
            Label { width: parent.width; text: card.caption; elide: Text.ElideRight; font.pixelSize: 12; opacity: 0.62; color: card.palette.text; visible: text !== "" }
        }
    }
}
