// One candle. fullness is how many windows are on that workspace.

import QtQuick
import qs.tokens
import qs.parts

Item {
    id: candle
    property int fullness: 0
    property bool lit: false
    property bool hollow: false
    property bool urgent: false
    width: 7
    height: 24

    readonly property int wax: fullness === 0 ? 5 : fullness === 1 ? 9 : fullness <= 3 ? 12 : 15

    Rectangle {
        id: stick
        anchors.bottom: parent.bottom
        width: parent.width
        height: candle.wax
        radius: 2
        color: candle.hollow ? "transparent" : candle.lit ? Theme.ink : Theme.inkSoft
        opacity: candle.fullness === 0 && !candle.lit ? 0.55 : 1
        border.width: candle.hollow ? 1 : 0
        border.color: Theme.inkSoft
        Behavior on height { NumberAnimation { duration: Theme.open; easing.type: Easing.OutCubic } }
    }
    // The flame from the logo, made simple enough to read at this size.
    Image {
        id: flame
        readonly property color color: candle.urgent ? Theme.tail : Theme.tip
        visible: candle.lit || candle.urgent
        anchors.bottom: stick.top
        anchors.bottomMargin: 1
        anchors.horizontalCenter: parent.horizontalCenter
        width: 7
        height: 8
        sourceSize: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio)
        source: "data:image/svg+xml;utf8," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 14 16"><path fill="#' + color.toString().slice(-6)
            + '" d="M3 .8C1.4 1 1.3 4 1.2 7.500 1 12.500 3.500 15.300 7 15.300 10.800 15.300 13 12.700 12.900 9.300 12.800 5.500 7 .300 3 .800Z"/></svg>')

        // Flickers one time to get your attention, then stays still.
        SequentialAnimation {
            running: candle.urgent && Theme.motion === "normal"
            NumberAnimation { target: flame; property: "opacity"; to: 0.25; duration: 120 }
            NumberAnimation { target: flame; property: "opacity"; to: 1; duration: 90 }
            NumberAnimation { target: flame; property: "opacity"; to: 0.45; duration: 110 }
            NumberAnimation { target: flame; property: "opacity"; to: 1; duration: 160 }
        }
    }
}
