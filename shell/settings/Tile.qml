// A picture you can pick, with its name under it. Used for looks, bars and
// animations. "busy" is true while you point at it, to play the preview.

import QtQuick
import qs.tokens
import qs.parts

Item {
    id: tile
    property string title: ""
    property string detail: ""
    property bool chosen: false
    property real shape: 0.62          // how tall the picture is
    property int focusReason: Qt.OtherFocusReason
    readonly property bool busy: mouse.containsMouse || activeFocus
    default property alias content: stage.data
    signal clicked

    implicitWidth: 150
    implicitHeight: frame.height + words.height + Theme.s2
    activeFocusOnTab: true
    onActiveFocusChanged: if (activeFocus && !mouse.pressed) focusReason = Qt.TabFocusReason
    Accessible.role: Accessible.RadioButton
    Accessible.name: title + (detail ? ". " + detail : "")
    Accessible.checked: chosen
    Accessible.onPressAction: clicked()
    Keys.onReturnPressed: clicked()
    Keys.onSpacePressed: clicked()

    Rectangle {
        id: frame
        width: parent.width
        height: Math.round(width * tile.shape)
        radius: Theme.radiusButton
        color: Theme.raised
        scale: mouse.pressed ? 0.96 : tile.busy ? 1.03 : 1
        Behavior on scale { NumberAnimation { duration: Theme.quick; easing.type: Theme.curve; easing.overshoot: 3 } }
        Item {
            id: stage
            anchors.fill: parent
            anchors.margins: 3
            clip: true
        }
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: "transparent"
            border.width: tile.chosen ? 3 : 1
            border.color: tile.chosen ? Theme.tip : Theme.line
        }
    }
    Column {
        id: words
        anchors { top: frame.bottom; topMargin: Theme.s1 + 1 }
        width: parent.width
        Label { width: parent.width; text: tile.title; bold: tile.chosen; horizontalAlignment: tile.detail ? Text.AlignLeft : Text.AlignHCenter }
        Label { width: parent.width; visible: text !== ""; text: tile.detail; soft: true; small: true; wrapMode: Text.WordWrap; maximumLineCount: 3 }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: tile.focusReason = Qt.MouseFocusReason
        onClicked: tile.clicked()
    }
    Focus {}
}
