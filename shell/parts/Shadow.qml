// One soft shadow, so a panel reads as in front of the windows. It's made of
// thin rings that get fainter. (Qt has a real one, but only from 6.9.)
// Put it inside the thing that needs it, before anything else.

import QtQuick
import qs.tokens

Item {
    id: shadow
    property int size: 16
    // Which sides get a shadow. A panel that hangs from the bar has none on top.
    property bool above: true
    property bool below: true
    anchors.fill: parent

    Repeater {
        model: shadow.size
        Rectangle {
            required property int index
            readonly property real fade: 1 - index / shadow.size
            anchors.fill: parent
            anchors.margins: -(index + 1)
            anchors.topMargin: shadow.above ? -(index + 1) : 0
            anchors.bottomMargin: shadow.below ? -(index + 1) : 0
            radius: Theme.radiusPanel + index + 1
            color: "transparent"
            border.width: 1
            border.color: Qt.rgba(0, 0, 0, 0.2 * fade * fade)
        }
    }
}
