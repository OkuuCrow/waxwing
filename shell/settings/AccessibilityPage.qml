// Settings from other pages that make things easier to see and use.

import QtQuick
import qs.tokens
import qs.parts

Column {
    id: page
    SettingLines {
        width: parent.width
        keys: Pages.keysOn("Accessibility")
        always: true
    }
    Label {
        visible: Config.v["colour.source"] === "palette"
        width: parent.width
        text: qsTr("Higher contrast works with colours from the wallpaper or one you pick. Right now you're using a ready-made palette.")
        soft: true
        wrapMode: Text.WordWrap
    }
    Section {
        width: parent.width
        title: qsTr("Screen reader")
        help: qsTr("Super+Alt+S starts and stops the Orca screen reader. It works on the lock screen too. Orca is a separate package called orca.")
    }
    Section {
        width: parent.width
        title: qsTr("Without a mouse")
        help: qsTr("Tab moves between controls, the arrow keys change them, and Space or Enter presses them. Super+Shift+/ shows every shortcut.")
    }
}
