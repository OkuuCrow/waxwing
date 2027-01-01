// CPU and RAM as two thin bars.

import QtQuick
import qs.tokens
import qs.parts

Card {
    id: card
    wide: Math.round(190 * Theme.scale)
    readonly property var ram: Daemon.sensors.ram ?? {}
    readonly property var rows: [
        { name: qsTr("CPU"), part: (Daemon.sensors.cpu?.use ?? 0) / 100 },
        { name: qsTr("RAM"), part: ram.total ? ram.used / ram.total : 0 }
    ]
    Column {
        width: parent.width
        spacing: Theme.s2
        Repeater {
            model: card.rows
            Column {
                id: row
                required property var modelData
                width: parent.width
                spacing: 3
                Item {
                    width: parent.width
                    height: name.height
                    Label { id: name; soft: true; text: row.modelData.name }
                    Label { anchors.right: parent.right; mono: true; text: Math.round(row.modelData.part * 100) + "%" }
                }
                Rectangle {
                    width: parent.width
                    height: 4
                    radius: 1
                    color: Theme.line
                    Rectangle { width: Math.round(parent.width * Math.min(1, row.modelData.part)); height: parent.height; radius: 1; color: Theme.ink }
                }
            }
        }
    }
}
