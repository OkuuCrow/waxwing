// One shortcut drawn as keys, like [Super] [Shift] [E].

import QtQuick
import qs.tokens
import qs.parts
import "Binds.js" as Binds

Row {
    id: row
    property string keys: ""
    spacing: Theme.s1 / 2
    Accessible.role: Accessible.StaticText
    Accessible.name: Binds.caps(keys).join(" ")

    Repeater {
        model: Binds.caps(row.keys)
        Rectangle {
            required property string modelData
            width: Math.max(height, label.implicitWidth + Theme.s2)
            height: label.implicitHeight + Theme.s1
            radius: Theme.radiusField
            color: Theme.raised
            Label {
                id: label
                anchors.centerIn: parent
                text: parent.modelData
                small: true
            }
        }
    }
}
