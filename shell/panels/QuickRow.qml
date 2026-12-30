// A line in quick settings that can open a list, and maybe has a switch.

import QtQuick
import qs.tokens
import qs.parts

ListItem {
    id: row
    property bool open_: false
    property bool canOpen: true
    property bool hasSwitch: false
    property bool on: false
    signal flipped
    signal opened
    width: parent?.width ?? 300
    clickable: canOpen
    onClicked: if (canOpen) opened()
    Icon {
        visible: row.canOpen
        name: row.open_ ? "chevron-up" : "chevron-down"
        size: 12
        color: Theme.inkSoft
        anchors.verticalCenter: parent.verticalCenter
    }
    Toggle {
        visible: row.hasSwitch
        on: row.on
        label: row.title
        onToggled: row.flipped()
        anchors.verticalCenter: parent.verticalCenter
    }
}
