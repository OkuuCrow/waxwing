// A tiny pretend window for the previews.

import QtQuick
import qs.tokens

Rectangle {
    id: mini
    property real line: 2             // the border
    property color second: border.color
    radius: 5
    color: Theme.plate
    border.width: line
    border.color: Theme.tip
    clip: true
    Column {
        x: mini.line + 5
        y: mini.line + 5
        width: parent.width - x * 2
        spacing: 4
        Rectangle { width: parent.width * 0.42; height: 4; radius: 2; color: Theme.tip }
        Repeater {
            model: Math.max(0, Math.min(9, Math.floor((mini.height - 22) / 7)))
            Rectangle {
                required property int index
                width: parent.width * [0.94, 0.8, 0.88, 0.55, 0.9, 0.72, 0.84, 0.4, 0.76][index]
                height: 3
                radius: 1.5
                color: Theme.inkSoft
                opacity: 0.55
            }
        }
    }
}
