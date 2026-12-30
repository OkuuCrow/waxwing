// Draws the monitors to scale. Drag one to move it, or use the arrow keys.

import QtQuick
import qs.tokens
import qs.parts
import "Layout.js" as Layout

Rectangle {
    id: map
    property var monitors: []
    property string chosen: ""
    signal picked(string name)
    signal moved(int x, int y)
    signal stepped(int right, int down)

    readonly property var on: monitors.filter(one => !one.off)
    // Everything together: the smallest box that holds all of them.
    readonly property var all: {
        const boxes = on.map(Layout.box);
        const x = Math.min(...boxes.map(box => box.x));
        const y = Math.min(...boxes.map(box => box.y));
        return { x: x, y: y, width: Math.max(...boxes.map(box => box.x + box.width)) - x, height: Math.max(...boxes.map(box => box.y + box.height)) - y };
    }
    readonly property real zoom: Math.min((width - Theme.s4 * 4) / all.width, (height - Theme.s4 * 2) / all.height, 0.14)

    height: Math.round(210 * Math.max(1, Theme.scale * 0.85))
    radius: Theme.radiusField
    color: Theme.dark ? Qt.darker(Theme.ground, 1.25) : Qt.darker(Theme.ground, 1.05)

    Repeater {
        model: map.on.length
        Rectangle {
            id: screen
            required property int index
            readonly property var monitor: map.on[index] ?? null
            readonly property var box: monitor ? Layout.box(monitor) : ({ x: 0, y: 0, width: 0, height: 0 })
            readonly property bool chosen: monitor?.name === map.chosen
            property int focusReason: Qt.OtherFocusReason

            // Where it belongs, plus how far it's being dragged.
            property real dragX: 0
            property real dragY: 0
            x: Math.round((map.width - map.all.width * map.zoom) / 2 + (box.x - map.all.x) * map.zoom + dragX)
            y: Math.round((map.height - map.all.height * map.zoom) / 2 + (box.y - map.all.y) * map.zoom + dragY)
            z: mouse.pressed ? 1 : 0
            // One pixel less leaves a thin gap between neighbours.
            width: Math.round(box.width * map.zoom) - 1
            height: Math.round(box.height * map.zoom) - 1
            radius: 2
            color: chosen ? Theme.raised : Theme.ground
            border.width: 1
            border.color: chosen ? Theme.inkSoft : Theme.line

            activeFocusOnTab: chosen
            onActiveFocusChanged: if (activeFocus && !mouse.pressed) focusReason = Qt.TabFocusReason
            Accessible.role: Accessible.RadioButton
            Accessible.name: Screens.title(monitor?.name ?? "")
            Accessible.description: qsTr("The arrow keys move it.")
            Accessible.checked: chosen
            Keys.onLeftPressed: map.stepped(-1, 0)
            Keys.onRightPressed: map.stepped(1, 0)
            Keys.onUpPressed: map.stepped(0, -1)
            Keys.onDownPressed: map.stepped(0, 1)
            // Space goes to the next monitor.
            Keys.onSpacePressed: map.picked(map.on[(index + 1) % map.on.length].name)

            // The top edge, so you can see which way up it is.
            Rectangle {
                visible: screen.chosen
                readonly property string turn: screen.monitor?.transform.replace("flipped-", "") ?? ""
                readonly property bool side: turn === "90" || turn === "270"
                width: side ? 3 : parent.width
                height: side ? parent.height : 3
                x: turn === "270" ? parent.width - width : 0
                y: turn === "180" ? parent.height - height : 0
                color: Theme.tip
            }
            Column {
                anchors.centerIn: parent
                width: parent.width - Theme.s2 * 2
                Label { width: parent.width; text: screen.monitor?.name ?? ""; horizontalAlignment: Text.AlignHCenter }
                Label {
                    width: parent.width
                    text: (screen.monitor?.mode ?? "").split("@")[0].replace("x", " x ")
                    soft: true
                    small: true
                    horizontalAlignment: Text.AlignHCenter
                }
            }
            MouseArea {
                id: mouse
                anchors.fill: parent
                cursorShape: map.on.length > 1 ? (pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor) : Qt.ArrowCursor
                preventStealing: true
                property point start
                onPressed: event => {
                    screen.focusReason = Qt.MouseFocusReason;
                    screen.forceActiveFocus();
                    map.picked(screen.monitor.name);
                    start = mapToItem(map, event.x, event.y);
                }
                onPositionChanged: event => {
                    if (map.on.length < 2)
                        return;
                    const here = mapToItem(map, event.x, event.y);
                    screen.dragX = here.x - start.x;
                    screen.dragY = here.y - start.y;
                }
                onReleased: {
                    const far = Math.abs(screen.dragX) + Math.abs(screen.dragY) > 4;
                    const x = Math.round(screen.box.x + screen.dragX / map.zoom);
                    const y = Math.round(screen.box.y + screen.dragY / map.zoom);
                    screen.dragX = 0;
                    screen.dragY = 0;
                    if (far)
                        map.moved(x, y);
                }
            }
            Focus {}
        }
    }
}
