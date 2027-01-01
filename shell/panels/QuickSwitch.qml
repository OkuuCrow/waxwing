// One on/off tile. It fills with colour when it's on, and the icon jumps.

import QtQuick
import qs.tokens
import qs.parts

Rectangle {
    id: tile
    property bool on: false
    property string icon: ""
    property string text: ""
    property int hue: 0
    property int focusReason: Qt.OtherFocusReason
    signal clicked

    implicitHeight: Math.round(Theme.control * (Theme.lively > 0 ? 1.4 : 1))
    radius: Theme.radiusButton + 2
    color: on ? Theme.lit : mouse.containsMouse ? Theme.raised : Theme.lively > 0 ? Theme.blend(Theme.plate, Theme.raised, 0.55) : "transparent"
    scale: mouse.pressed ? 0.95 : 1
    activeFocusOnTab: true
    onActiveFocusChanged: if (activeFocus && !mouse.pressed) focusReason = Qt.TabFocusReason
    Behavior on color { ColorAnimation { duration: Theme.quick } }
    Behavior on scale { NumberAnimation { duration: Theme.quick; easing.type: Theme.curve; easing.overshoot: 3 } }
    Accessible.role: Accessible.CheckBox
    Accessible.name: text
    Accessible.checked: on
    Accessible.onToggleAction: clicked()
    Keys.onReturnPressed: event => { if (!event.isAutoRepeat) clicked(); }
    Keys.onSpacePressed: event => { if (!event.isAutoRepeat) clicked(); }

    onOnChanged: if (!Theme.still) jump.restart()
    SequentialAnimation {
        id: jump
        NumberAnimation { target: symbol; property: "scale"; to: 0.6; duration: Theme.ms(80) }
        NumberAnimation { target: symbol; property: "scale"; to: 1; duration: Theme.ms(320); easing.type: Theme.curve; easing.overshoot: 5 }
    }

    Rectangle {
        id: dot
        x: Theme.s1 + 3
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(parent.height - 10, Math.round(Theme.icon * 1.9))
        height: width
        radius: Math.min(width / 2, Theme.radiusButton)
        color: tile.on && Theme.lively > 0 ? Theme.tip : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.quick } }
        Icon {
            id: symbol
            anchors.centerIn: parent
            name: tile.icon
            color: tile.on && Theme.lively > 0 ? Theme.tipInk : tile.on ? Theme.ink : Theme.lively === 0 ? Theme.inkSoft : Theme.hue(tile.hue)
        }
    }
    Label {
        anchors { left: dot.right; leftMargin: Theme.s2; right: parent.right; rightMargin: Theme.s2; verticalCenter: parent.verticalCenter }
        text: tile.text
        soft: !tile.on && Theme.lively === 0
        bold: tile.on && Theme.lively > 0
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
