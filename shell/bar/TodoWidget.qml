// The to-do list, with how many things are left.
import QtQuick
import qs.tokens
import qs.parts

BarButton {
    id: button
    hue: 2
    panel: "todo"
    readonly property var waiting: Daemon.todo.filter(one => !one.done)
    readonly property bool late: waiting.some(one => one.late)
    tip: waiting.length === 0 ? qsTr("Nothing to do") : waiting.slice(0, 5).map(one => one.text).join("\n")
    Row {
        spacing: 5
        height: parent.height
        Icon { name: "todo"; color: button.late ? Theme.hot : button.tint; anchors.verticalCenter: parent.verticalCenter }
        Label {
            visible: button.waiting.length > 0
            text: button.waiting.length
            mono: true
            font.pixelSize: Theme.textBar
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
