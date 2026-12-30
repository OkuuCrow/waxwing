// A volume slider for one speaker, microphone or app.

import QtQuick
import qs.tokens
import qs.parts

Item {
    id: root
    property var node
    property string icon: "volume"
    property string image: ""
    property string label: ""
    property bool open_: false
    property bool canOpen: true
    signal opened
    height: Theme.control

    IconButton {
        id: mute
        visible: root.image === ""
        icon: root.icon
        label: qsTr("Mute %1").arg(root.label)
        contentColor: Theme.inkSoft
        onClicked: root.node.audio.muted = !root.node.audio.muted
    }
    Image {
        visible: root.image !== ""
        source: root.image
        x: Theme.s2 - 1
        width: 18
        height: 18
        sourceSize: Qt.size(36, 36)
        anchors.verticalCenter: parent.verticalCenter
        opacity: root.node?.audio?.muted ? 0.4 : 1
        MouseArea { anchors.fill: parent; onClicked: root.node.audio.muted = !root.node.audio.muted }
    }
    Slider {
        anchors { left: mute.right; leftMargin: Theme.s1; right: number.left; rightMargin: Theme.s2; verticalCenter: parent.verticalCenter }
        label: root.label
        value: root.node?.audio?.volume ?? 0
        opacity: root.node?.audio?.muted ? 0.5 : 1
        onMoved: value => {
            root.node.audio.muted = false;
            root.node.audio.volume = value;
        }
    }
    Label {
        id: number
        anchors { right: arrow.left; verticalCenter: parent.verticalCenter }
        width: Math.round(36 * Theme.scale)
        horizontalAlignment: Text.AlignRight
        mono: true
        font.pixelSize: Theme.textBar
        text: Math.round((root.node?.audio?.volume ?? 0) * 100) + "%"
    }
    IconButton {
        id: arrow
        visible: root.canOpen
        width: root.canOpen ? implicitWidth : 4
        anchors.right: parent.right
        icon: root.open_ ? "chevron-up" : "chevron-down"
        label: qsTr("Choose a device")
        contentColor: Theme.inkSoft
        onClicked: root.opened()
    }
}
