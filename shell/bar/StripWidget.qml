// The strip map as its own widget, next to the candles.
import QtQuick
import qs.tokens

Item {
    property string output: ""
    height: parent?.height ?? Theme.barHeight
    implicitWidth: map.visible ? map.implicitWidth + Theme.s2 * 2 : 0
    StripMap {
        id: map
        output: parent.output
        anchors.centerIn: parent
    }
}
