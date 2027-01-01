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

    // The line. The full part has your colour in it.
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: Theme.lively > 0 ? 8 : 4
        radius: height / 2
        color: Theme.line
        Rectangle {
            width: Math.max(parent.height, slider.place * (parent.width - 8) + 4)
            height: parent.height
            radius: height / 2
            color: Theme.lively > 0 ? Theme.tip : Theme.inkSoft
            gradient: Theme.lively === 2 ? warm : null
            Gradient {
                id: warm
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Theme.blend(Theme.tip, Theme.tail, 0.75) }
                GradientStop { position: 1; color: Theme.tip }
            }
        }
    }
    Rectangle {
        id: knob
        anchors.verticalCenter: parent.verticalCenter
        x: slider.place * (parent.width - width)
        width: Theme.lively > 0 ? 8 : 6
        height: 18
        radius: width / 2
        color: Theme.lively > 0 ? Theme.ink : Theme.tip
        scale: mouse.pressed ? 1.3 : mouse.containsMouse ? 1.12 : 1
        Behavior on scale { NumberAnimation { duration: Theme.quick; easing.type: Theme.curve; easing.overshoot: 3 } }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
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
