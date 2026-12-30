// The time in other places. Drag the slider to see what time it'll be there
// at another time here.

import QtQuick
import qs.tokens
import qs.parts

Column {
    id: root
    property bool showing: false
    property var clocks: []
    property int offset: 0
    spacing: 2
    visible: (Config.v["calendar.world_clocks"] ?? []).length > 0

    function load() {
        Daemon.ask("calendar.clocks", { offset: offset }, answer => clocks = answer ?? []);
    }
    onShowingChanged: {
        if (showing) {
            offset = 0;
            load();
        }
    }
    Component.onCompleted: load()
    Timer { interval: 20000; repeat: true; running: root.showing; onTriggered: root.load() }

    Repeater {
        model: root.clocks
        Item {
            required property var modelData
            width: root.width
            height: Math.round(24 * Theme.scale)
            Label { text: parent.modelData.city; soft: true; anchors.verticalCenter: parent.verticalCenter }
            Label {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                mono: true
                text: {
                    const time = new Date(2000, 0, 1, parent.modelData.hour, parent.modelData.minute);
                    const day = parent.modelData.days;
                    return (day > 0 ? qsTr("tomorrow") + "  " : day < 0 ? qsTr("yesterday") + "  " : "") + Format.time(time);
                }
            }
        }
    }
    Item {
        width: parent.width
        height: Math.round(26 * Theme.scale)
        Label {
            id: here
            width: Math.round(92 * Theme.scale)
            anchors.verticalCenter: parent.verticalCenter
            small: true
            soft: true
            text: root.offset === 0 ? qsTr("Now") : qsTr("at %1").arg(Format.time(new Date(Date.now() + root.offset * 60000)))
        }
        Slider {
            anchors { left: here.right; right: parent.right; verticalCenter: parent.verticalCenter }
            label: qsTr("Hours from now")
            from: -720
            to: 720
            step: 30
            value: root.offset
            onMoved: value => {
                root.offset = value;
                root.load();
            }
        }
    }
}
