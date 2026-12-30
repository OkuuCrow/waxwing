// A candle that burns down while the timer runs.

import QtQuick
import qs.tokens
import qs.parts

Item {
    id: root
    width: row.width
    height: 24
    property real remaining: 0
    readonly property var timer: Daemon.timer
    readonly property real part: timer ? Math.max(0, Math.min(1, remaining / timer.length)) : 0

    Timer {
        interval: 1000
        repeat: true
        running: root.timer !== null
        triggeredOnStart: true
        onTriggered: root.remaining = root.timer.ends - Date.now() / 1000
    }
    Row {
        id: row
        spacing: 5
        height: parent.height
        Item {
            width: 7
            height: parent.height
            Rectangle {
                id: wax
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 2
                width: 7
                height: 3 + 11 * root.part
                radius: 2
                color: Theme.ink
            }
            Rectangle {
                anchors { bottom: wax.top; bottomMargin: 1; horizontalCenter: parent.horizontalCenter }
                width: 5
                height: 7
                radius: 3
                topLeftRadius: 1
                color: Theme.tip
            }
        }
        Label {
            text: Format.clock(root.remaining)
            mono: true
            font.pixelSize: Theme.textBar
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
