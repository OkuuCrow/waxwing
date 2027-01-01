// One candle. fullness is how many windows are on that workspace.

import QtQuick
import qs.tokens
import qs.parts

Item {
    id: candle
    property int fullness: 0
    property bool lit: false
    property bool waiting: false      // the flame is still flying over
    property bool hollow: false
    property bool urgent: false
    width: 8
    height: 25

    readonly property int wax: fullness === 0 ? 6 : fullness === 1 ? 10 : fullness <= 3 ? 13 : 16
    readonly property bool burning: (lit && !waiting) || urgent
    onBurningChanged: {
        if (!Theme.flicker)
            return;
        if (burning)
            flare.restart();
        else
            smoke.restart();
    }

    Rectangle {
        id: stick
        anchors.bottom: parent.bottom
        width: parent.width
        height: candle.wax
        radius: 2.5
        // Without a flame, the candle itself has to show where you are.
        color: candle.hollow ? "transparent" : candle.burning && !Theme.flames ? (candle.lit ? Theme.tip : Theme.tail) : candle.lit ? Theme.ink : Theme.lively === 2 ? Theme.blend(Theme.inkSoft, Theme.tail, 0.25) : Theme.inkSoft
        opacity: candle.fullness === 0 && !candle.lit ? 0.55 : 1
        border.width: candle.hollow ? 1 : 0
        border.color: candle.lit && !Theme.flames ? Theme.tip : Theme.inkSoft
        Behavior on height { NumberAnimation { duration: Theme.open; easing.type: Theme.curve; easing.overshoot: 2.5 } }
        Behavior on color { ColorAnimation { duration: Theme.quick } }
        // A drop of wax that ran down the side.
        Rectangle {
            visible: Theme.lively === 2 && !candle.hollow && candle.wax > 8
            x: parent.width - 1.5
            y: 2
            width: 2.5
            height: parent.height * 0.45
            radius: 1.25
            color: parent.color
        }
    }
    FlameShape {
        id: flame
        visible: candle.burning && Theme.flames
        color: candle.urgent && !candle.lit ? Theme.tail : Theme.tip
        anchors { bottom: stick.top; bottomMargin: 1; horizontalCenter: parent.horizontalCenter }
        transformOrigin: Item.Bottom

        // It flares up when it's lit.
        SequentialAnimation {
            id: flare
            NumberAnimation { target: flame; property: "scale"; from: 0.3; to: 1.35; duration: Theme.ms(130); easing.type: Easing.OutQuad }
            NumberAnimation { target: flame; property: "scale"; to: 1; duration: Theme.ms(260); easing.type: Easing.OutBack }
        }
        // Flickers for a moment to get your attention.
        SequentialAnimation {
            running: candle.urgent && Theme.flicker
            loops: 3
            NumberAnimation { target: flame; property: "opacity"; to: 0.25; duration: 120 }
            NumberAnimation { target: flame; property: "opacity"; to: 1; duration: 90 }
            NumberAnimation { target: flame; property: "opacity"; to: 0.45; duration: 110 }
            NumberAnimation { target: flame; property: "opacity"; to: 1; duration: 160 }
        }
    }
    // One puff of smoke when it goes out.
    Rectangle {
        id: puff
        width: 4
        height: 4
        radius: 2
        opacity: 0
        visible: opacity > 0
        color: Theme.inkSoft
        anchors.horizontalCenter: parent.horizontalCenter
        ParallelAnimation {
            id: smoke
            NumberAnimation { target: puff; property: "y"; from: stick.y - 5; to: stick.y - 14; duration: Theme.ms(520); easing.type: Easing.OutQuad }
            NumberAnimation { target: puff; property: "scale"; from: 0.6; to: 1.7; duration: Theme.ms(520) }
            NumberAnimation { target: puff; property: "opacity"; from: 0.7; to: 0; duration: Theme.ms(520) }
        }
    }
}
