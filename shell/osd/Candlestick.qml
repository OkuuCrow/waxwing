// The volume or brightness as a candle. More makes it taller and the flame
// bigger. Muting blows it out.

import QtQuick
import qs.tokens
import qs.parts
import qs.bar

Item {
    id: stick
    property real value: 0
    property bool muted: false
    property bool light: false         // brightness, so the flame counts more
    readonly property int tall: 118
    width: 64
    height: tall + 34

    property real shown: Math.max(0, Math.min(1.5, value))
    Behavior on shown { NumberAnimation { duration: Theme.ms(260); easing.type: Theme.curve; easing.overshoot: 1.6 } }
    onValueChanged: if (Theme.flicker) lean.restart()
    onMutedChanged: if (muted && Theme.flicker) smoke.restart()

    // The dish it stands in
    Rectangle { anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } width: 46; height: 6; radius: 3; color: Theme.inkSoft }
    // How tall it could be
    Rectangle {
        anchors { bottom: parent.bottom; bottomMargin: 6; horizontalCenter: parent.horizontalCenter }
        width: 20
        height: stick.tall
        radius: 6
        color: Theme.line
        opacity: 0.45
    }
    Rectangle {
        id: wax
        anchors { bottom: parent.bottom; bottomMargin: 5; horizontalCenter: parent.horizontalCenter }
        width: 20
        height: Math.max(5, Math.min(1, stick.shown) * stick.tall)
        radius: 5
        color: Theme.wax
        Behavior on opacity { NumberAnimation { duration: Theme.quick } }
        opacity: stick.muted ? 0.5 : 1
        // Wax that ran down
        Rectangle { visible: parent.height > 26; x: -3; y: 3; width: 7; height: Math.min(34, parent.height * 0.4); radius: 3.5; color: parent.color }
        Rectangle { visible: parent.height > 50; x: 16; y: 4; width: 6; height: Math.min(20, parent.height * 0.2); radius: 3; color: parent.color }
        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: -4; width: 2; height: 5; color: Theme.inkSoft }
    }
    FlameShape {
        id: flame
        visible: Theme.flames && !stick.muted && stick.shown > 0.005
        width: 18
        height: 21
        anchors { bottom: wax.top; bottomMargin: 2; horizontalCenter: parent.horizontalCenter }
        transformOrigin: Item.Bottom
        color: Theme.tip
        scale: stick.light ? 0.45 + stick.shown * 0.85 : 0.75 + stick.shown * 0.35
        FlameShape {
            width: 9
            height: 11
            anchors { bottom: parent.bottom; bottomMargin: 1; horizontalCenter: parent.horizontalCenter }
            color: Theme.tail
        }
        SequentialAnimation {
            id: lean
            NumberAnimation { target: flame; property: "rotation"; to: 14; duration: Theme.ms(90) }
            NumberAnimation { target: flame; property: "rotation"; to: -8; duration: Theme.ms(130) }
            NumberAnimation { target: flame; property: "rotation"; to: 0; duration: Theme.ms(260); easing.type: Easing.OutBack }
        }
    }
    Repeater {
        id: puffs
        model: 3
        Rectangle {
            required property int index
            property real part: smoke.part * 1.5 - index * 0.22
            visible: part > 0 && part < 1
            width: 5 + part * 8
            height: width
            radius: width / 2
            color: Theme.inkSoft
            opacity: (1 - part) * 0.7
            x: stick.width / 2 - width / 2 + Math.sin(part * 5 + index) * 6
            y: wax.y - 8 - part * 34
        }
    }
    NumberAnimation {
        id: smoke
        property real part: 0
        target: smoke
        property: "part"
        from: 0
        to: 1
        duration: Theme.ms(1000)
    }
}
