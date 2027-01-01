// A small candle that's out. If flames may move, you see it go out with one
// wisp of smoke, and each letter you type makes a spark on the wick.

import QtQuick
import QtQuick.Shapes
import qs.tokens

Item {
    id: candle
    property bool blowOut: false
    property int typed: 0
    property int before: 0
    onTypedChanged: {
        if (typed > before && blowOut && !still) {
            spark.side = Math.random() * 2 - 1;
            fly.restart();
        }
        before = typed;
    }
    readonly property bool still: !Theme.flicker
    width: 22
    height: 86

    onBlowOutChanged: if (blowOut && !still) goingOut.start()
    Component.onCompleted: if (blowOut && !still) goingOut.start()

    Rectangle {
        id: stick
        anchors.bottom: parent.bottom
        width: 22
        height: 42
        radius: 6
        color: Theme.wax
        // Wax that ran down
        Rectangle { x: -3; y: 3; width: 8; height: 22; radius: 4; color: parent.color }
        Rectangle { x: 16; y: 5; width: 8; height: 13; radius: 4; color: parent.color }
        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: -4; width: 2; height: 5; color: Theme.inkSoft }
    }
    // The same flame as on the bar, twice as big.
    Image {
        id: flame
        visible: !candle.still
        anchors.bottom: stick.top
        anchors.bottomMargin: 2
        width: 22
        height: 25
        anchors.horizontalCenter: stick.horizontalCenter
        transformOrigin: Item.Bottom
        sourceSize: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio)
        source: "data:image/svg+xml;utf8," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 14 16"><path fill="#' + Theme.tip.toString().slice(-6)
            + '" d="M3 .8C1.4 1 1.3 4 1.2 7.500 1 12.500 3.500 15.300 7 15.300 10.800 15.300 13 12.700 12.900 9.300 12.800 5.500 7 .300 3 .800Z"/></svg>')
    }
    Rectangle {
        id: spark
        property real side: 0
        property real part: 1
        visible: part < 1
        width: 6 - part * 3
        height: width
        radius: width / 2
        color: part < 0.4 ? Theme.tail : Theme.tip
        opacity: 1 - part * part
        x: stick.width / 2 - width / 2 + side * part * 16
        y: stick.y - 5 - Math.sin(part * 2.2) * 18
        NumberAnimation { id: fly; target: spark; property: "part"; from: 0; to: 1; duration: Theme.ms(420); easing.type: Easing.OutQuad }
    }
    Shape {
        id: smoke
        opacity: 0
        x: stick.width / 2 - 7
        width: 14
        height: 30
        y: stick.y - height
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: Theme.inkSoft
            strokeWidth: 1.5
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            startX: 7
            startY: 28
            PathCubic { x: 8; y: 2; control1X: 1; control1Y: 19; control2X: 14; control2Y: 12 }
        }
    }

    SequentialAnimation {
        id: goingOut
        ParallelAnimation {
            NumberAnimation { target: flame; property: "scale"; to: 0.3; duration: 160; easing.type: Easing.InQuad }
            NumberAnimation { target: flame; property: "opacity"; to: 0; duration: 160 }
            NumberAnimation { target: smoke; property: "opacity"; to: 0.8; duration: 160 }
        }
        ParallelAnimation {
            NumberAnimation { target: smoke; property: "opacity"; to: 0; duration: 340 }
            NumberAnimation { target: smoke; property: "y"; from: 6; to: -4; duration: 340; easing.type: Easing.OutQuad }
        }
    }
}
