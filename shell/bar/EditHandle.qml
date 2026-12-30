// Covers a widget while you're moving things around on the bar. Drag it to
// a new place, or use the arrows and the cross.

import QtQuick
import qs.tokens
import qs.parts

Rectangle {
    id: handle
    property string widget: ""
    property string side: ""
    property int place: 0
    property string output: ""
    color: Qt.alpha(Theme.raised, mouse.containsMouse ? 0.7 : 0.35)
    border.width: 1
    border.color: mouse.pressed ? Theme.tip : Theme.line
    z: 10

    function lists() {
        return { left: Array.from(Config.v["bar.left"]), center: Array.from(Config.v["bar.center"]), right: Array.from(Config.v["bar.right"]) };
    }
    function save(all) {
        for (const name of ["left", "center", "right"])
            Daemon.set("bar." + name, all[name]);
    }
    function remove() {
        const all = lists();
        all[side].splice(place, 1);
        save(all);
    }
    // Moves one step. At the end of a group it goes to the next group.
    function step(by) {
        const all = lists();
        const order = ["left", "center", "right"];
        all[side].splice(place, 1);
        let to = side;
        let where = place + by;
        if (where < 0 || where > all[side].length) {
            to = order[order.indexOf(side) + by] ?? side;
            where = by > 0 ? 0 : all[to].length;
            if (to === side)
                where = place;
        }
        all[to].splice(where, 0, widget);
        save(all);
    }

    activeFocusOnTab: true
    Keys.onLeftPressed: step(-1)
    Keys.onRightPressed: step(1)
    Keys.onDeletePressed: remove()
    Accessible.role: Accessible.Button
    Accessible.name: qsTr("Move %1. Use left and right, or Delete to take it off.").arg(widget)

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.SizeHorCursor
        property real start: 0
        onPressed: event => start = event.x
        // Every time you drag past half its width it moves one place.
        onPositionChanged: event => {
            const gap = event.x - start;
            if (Math.abs(gap) > Math.max(30, handle.width * 0.6)) {
                start = event.x;
                handle.step(gap > 0 ? 1 : -1);
            }
        }
    }
    Label {
        // These two can be empty, so say what they are.
        visible: handle.widget === "space" || handle.widget === "window-title"
        anchors.centerIn: parent
        text: handle.widget === "space" ? qsTr("space") : qsTr("window title")
        small: true
    }
    // The cross that takes it off the bar.
    Rectangle {
        width: 13
        height: 13
        radius: 3
        color: Theme.ground
        anchors { right: parent.right; top: parent.top; margins: 1 }
        Icon { name: "close"; size: 10; anchors.centerIn: parent }
        MouseArea { anchors.fill: parent; anchors.margins: -2; cursorShape: Qt.PointingHandCursor; onClicked: handle.remove() }
    }
}
