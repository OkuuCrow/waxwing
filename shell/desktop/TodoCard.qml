// The first few things to do. Click one to finish it.

import QtQuick
import qs.tokens
import qs.parts

Card {
    id: card
    readonly property var list: Daemon.todo.filter(one => !one.done).slice(0, 6)
    Column {
        width: parent.width
        Repeater {
            model: card.list
            ListItem {
                required property var modelData
                required property int index
                x: -Theme.s2
                width: parent.width + Theme.s2 * 2
                title: modelData.text
                icon: "square"
                tint: modelData.late ? Theme.hot : Theme.hue(index)
                onClicked: Daemon.ask("todo.done", { place: modelData.place, text: modelData.text })
            }
        }
        Label {
            visible: card.list.length === 0
            width: parent.width
            soft: true
            text: qsTr("Nothing to do.")
        }
        TapHandler { acceptedButtons: Qt.RightButton; onTapped: Shell.openPanel("todo") }
    }
}
