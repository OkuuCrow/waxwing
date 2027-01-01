// A small bunch of berries. Waxwings love those. One berry for each window,
// up to three, and the bunch you're on is red.

import QtQuick
import qs.tokens
import qs.parts

Item {
    id: bunch
    property int fullness: 0
    property bool lit: false
    property bool hollow: false
    property bool urgent: false
    readonly property int count: Math.max(1, Math.min(3, fullness))
    readonly property color color: urgent && !lit ? Theme.tail : lit ? Theme.tip : Theme.lively === 0 ? Theme.inkSoft : Theme.blend(Theme.inkSoft, Theme.hue(2), 0.55)
    readonly property int big: 9
    width: count === 1 ? big : big * 1.75
    height: 24
    Behavior on width { NumberAnimation { duration: Theme.open; easing.type: Theme.curve } }

    // Gives it a shake when you arrive.
    onLitChanged: if (lit && !Theme.still) shake.restart()
    SequentialAnimation {
        id: shake
        NumberAnimation { target: bunch; property: "rotation"; to: 16; duration: Theme.ms(90) }
        NumberAnimation { target: bunch; property: "rotation"; to: -11; duration: Theme.ms(120) }
        NumberAnimation { target: bunch; property: "rotation"; to: 0; duration: Theme.ms(280); easing.type: Easing.OutBack; easing.overshoot: 3 }
    }
    transformOrigin: Item.Top

    // The stem
    Rectangle {
        x: Math.round(bunch.width / 2)
        y: 2
        width: 1.5
        height: 7
        radius: 1
        color: Theme.inkSoft
        rotation: 12
    }
    Repeater {
        model: bunch.count
        Rectangle {
            id: berry
            required property int index
            readonly property bool empty: bunch.fullness === 0
            width: empty && !bunch.lit ? 6 : bunch.big
            height: width
            radius: width / 2
            // One in the middle, two next to each other, a third under them.
            x: bunch.count === 1 ? (bunch.width - width) / 2 : index === 2 ? (bunch.width - width) / 2 : index * (bunch.width - width)
            y: index === 2 ? 13 : 7
            color: bunch.hollow || (empty && !bunch.lit) ? "transparent" : bunch.color
            border.width: bunch.hollow || (empty && !bunch.lit) ? 1.5 : 0
            border.color: bunch.color
            scale: 0
            Component.onCompleted: scale = 1
            Behavior on scale { NumberAnimation { duration: Theme.open; easing.type: Theme.curve; easing.overshoot: 2.6 } }
            Behavior on color { ColorAnimation { duration: Theme.quick } }
            Rectangle {
                visible: berry.border.width === 0
                x: 2
                y: 2
                width: 2.5
                height: 2.5
                radius: 1.25
                color: "white"
                opacity: 0.65
            }
        }
    }
}
