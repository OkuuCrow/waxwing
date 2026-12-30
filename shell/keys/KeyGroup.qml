// One group in the shortcut list, like "Windows".

import QtQuick
import qs.tokens
import qs.parts
import "Binds.js" as Binds
import "ActionNames.js" as ActionNames

Column {
    id: group
    property string name: ""
    property var rows: []
    spacing: Theme.s1

    Label {
        text: group.name
        bold: true
        bottomPadding: Theme.s1
    }
    Repeater {
        model: group.rows
        Item {
            id: line
            required property var modelData
            width: group.width
            height: Math.max(words.height, keys.height)
            Label {
                id: words
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - keys.width - Theme.s2
                text: ActionNames.name(line.modelData)
                wrapMode: Text.WordWrap
            }
            // More than one shortcut for the same thing: [Super] [←] or [H]
            Row {
                id: keys
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.s2
                Repeater {
                    model: line.modelData.keys
                    Row {
                        id: one
                        required property string modelData
                        required property int index
                        spacing: Theme.s2
                        Label {
                            visible: one.index > 0
                            text: qsTr("or")
                            soft: true
                            small: true
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        KeyCaps { keys: one.index === 0 ? one.modelData : Binds.shorter(one.modelData, line.modelData.keys[0]) }
                    }
                }
            }
        }
    }
}
