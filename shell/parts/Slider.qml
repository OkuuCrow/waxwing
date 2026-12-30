// A slider. "moved" fires while you drag it, "released" once at the end.

import QtQuick
import qs.tokens

Item {
    id: slider
    property real value: 0
    property real from: 0
    property real to: 1
    property real step: 0
    property string label: ""
    // Turn this off on pages that scroll, so scrolling past doesn't change it.
    property bool wheel: true
    property int focusReason: Qt.OtherFocusReason
    signal moved(real value)
    signal released(real value)

    // While dragging, show the pointer's place and not the slower real value.
    property real held: value
    readonly property real shown: mouse.pressed ? held : value
    readonly property real place: to > from ? Math.max(0, Math.min(1, (shown - from) / (to - from))) : 0

    implicitWidth: 160
    implicitHeight: 22
    activeFocusOnTab: true
    onActiveFocusChanged: if (activeFocus && !mouse.pressed) focusReason = Qt.TabFocusReason

    function change(value) {
        if (step > 0)
            value = Math.round((value - from) / step) * step + from;
        held = Math.max(from, Math.min(to, value));
        moved(held);
    }
    function nudge(steps) {
        change(slider.value + steps * (step > 0 ? step : (to - from) / 20));
        released(held);
    }

    Accessible.role: Accessible.Slider
    Accessible.name: label
    Keys.onLeftPressed: nudge(-1)
    Keys.onRightPressed: nudge(1)
    Keys.onDownPressed: nudge(-1)
    Keys.onUpPressed: nudge(1)

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 4
        radius: 2
        color: Theme.line
        Rectangle {
            width: slider.place * parent.width
            height: parent.height
            radius: 2
            color: Theme.inkSoft
        }
    }
    Rectangle {
        id: knob
        property int radius_: 3
        anchors.verticalCenter: parent.verticalCenter
        x: slider.place * (parent.width - width)
        width: 6
        height: 18
        radius: 3
        color: Theme.tip
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        function at(x) {
            slider.change(slider.from + (x - 3) / (width - 6) * (slider.to - slider.from));
        }
        onPressed: event => {
            slider.focusReason = Qt.MouseFocusReason;
            at(event.x);
        }
        onPositionChanged: event => at(event.x)
        onReleased: slider.released(slider.held)
        onWheel: event => {
            if (slider.wheel)
                slider.nudge(event.angleDelta.y > 0 ? 1 : -1);
            else
                event.accepted = false;
        }
    }
    Focus {}
}
