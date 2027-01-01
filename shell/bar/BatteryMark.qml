// A battery with the real amount in it, and the number next to it.
import QtQuick
import qs.tokens
import qs.parts

Row {
    id: mark
    property int percent: 0
    property bool charging: false
    readonly property bool low: percent <= 15 && !charging
    spacing: 5
    Rectangle {
        width: 22
        height: 12
        radius: 4
        color: "transparent"
        border.width: 1.5
        border.color: mark.low ? Theme.tail : Theme.ink
        anchors.verticalCenter: parent.verticalCenter
        Rectangle {
            x: 3
            y: 3
            height: parent.height - 6
            width: Math.max(1, (parent.width - 6) * mark.percent / 100)
            radius: 1.5
            color: mark.low ? Theme.tail : Theme.lively === 0 ? Theme.ink : Theme.good
            Behavior on width { NumberAnimation { duration: Theme.ms(600); easing.type: Easing.OutCubic } }
        }
    }
    Icon {
        visible: mark.charging
        name: "charging"
        size: 12
        anchors.verticalCenter: parent.verticalCenter
    }
    Label {
        text: mark.percent + "%"
        mono: true
        font.pixelSize: Theme.textBar
        color: mark.low ? Theme.tail : Theme.ink
        anchors.verticalCenter: parent.verticalCenter
    }
}
