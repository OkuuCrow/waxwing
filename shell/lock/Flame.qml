// A small candle. When the screen locks its flame goes out, with one wisp
// of smoke. It takes half a second, happens once, and then nothing moves.

import QtQuick
import QtQuick.Shapes
import qs.tokens

Item {
    id: candle
    property bool blowOut: false
    readonly property bool still: Theme.motion === "off"
    width: 14
    height: 60

    onBlowOutChanged: if (blowOut && !still) goingOut.start()
    Component.onCompleted: if (blowOut && !still) goingOut.start()

    Rectangle {
        id: stick
        anchors.bottom: parent.bottom
        width: 14
        height: 24
        radius: 4
        color: Theme.inkSoft
    }
    // The same flame as on the bar, twice as big.
    Image {
        id: flame
        visible: !candle.still
        anchors.bottom: stick.top
        anchors.bottomMargin: 2
        width: 14
        height: 16
        transformOrigin: Item.Bottom
        sourceSize: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio)
        source: "data:image/svg+xml;utf8," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 14 16"><path fill="#' + Theme.tip.toString().slice(-6)
            + '" d="M3 .8C1.4 1 1.3 4 1.2 7.500 1 12.500 3.500 15.300 7 15.300 10.800 15.300 13 12.700 12.900 9.300 12.800 5.500 7 .300 3 .800Z"/></svg>')
    }
    Shape {
        id: smoke
        opacity: 0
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
