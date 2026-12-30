// The colours in use right now, with what each one is for.

import QtQuick
import qs.tokens
import qs.parts

Grid {
    id: strip
    columns: width > 620 * Theme.scale ? 10 : 5
    rowSpacing: Theme.s2
    bottomPadding: Theme.s2

    Repeater {
        model: [
            { name: qsTr("Behind"), color: Theme.ground }, { name: qsTr("Surface"), color: Theme.raised },
            { name: qsTr("Lines"), color: Theme.line }, { name: qsTr("Quiet text"), color: Theme.inkSoft },
            { name: qsTr("Text"), color: Theme.ink }, { name: qsTr("Active"), color: Theme.tip },
            { name: qsTr("Attention"), color: Theme.tail }, { name: qsTr("Good"), color: Theme.good },
            { name: qsTr("Warning"), color: Theme.warn }, { name: qsTr("Trouble"), color: Theme.hot }
        ]
        Column {
            required property var modelData
            width: strip.width / strip.columns
            spacing: Theme.s1
            Rectangle {
                width: parent.width
                height: 30
                color: modelData.color
                // The first one is the same colour as the window.
                border.width: modelData.color === Theme.ground ? 1 : 0
                border.color: Theme.line
            }
            Label {
                width: parent.width - 2
                text: modelData.name
                small: true
                soft: true
            }
        }
    }
}
