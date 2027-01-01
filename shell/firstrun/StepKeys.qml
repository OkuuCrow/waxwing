// Step 5: the shortcuts that get you furthest.

import QtQuick
import qs.tokens
import qs.parts
import qs.keys

Column {
    spacing: Theme.s2
    // Tapping Super alone only works on newer niri versions.
    readonly property bool tap: (Config.v["windows.tap_super"] ?? false) && (Daemon.hello.niri[0] > 26 || Daemon.hello.niri[0] === 26 && Daemon.hello.niri[1] >= 12)

    Repeater {
        model: [
            { keys: tap ? "Mod" : "Mod+O", text: qsTr("See every window. Again to go back.") },
            { keys: "Mod+Space", text: qsTr("Search apps, files and settings") },
            { keys: "Mod+T", text: qsTr("Open a terminal") },
            { keys: "Mod+Q", text: qsTr("Close the window") },
            { keys: "Mod+Left", more: "Right", text: qsTr("Go to the window next to this one") },
            { keys: "Mod+Ctrl+Left", more: "Right", text: qsTr("Move the window") },
            { keys: "Mod+1 … 9", text: qsTr("Go to a workspace") },
            { keys: "Mod+F", text: qsTr("Make the window as wide as the screen") },
            { keys: "Mod+Alt+L", text: qsTr("Lock the screen") },
            { keys: "Mod+Shift+Slash", text: qsTr("Every other shortcut") }
        ]
        Item {
            id: line
            required property var modelData
            width: parent.width
            height: caps.height
            Row {
                id: caps
                spacing: Theme.s1 / 2
                KeyCaps { keys: line.modelData.keys }
                KeyCaps { visible: "more" in line.modelData; keys: line.modelData.more ?? "" }
            }
            Label {
                x: Math.round(190 * Theme.scale)
                width: parent.width - x
                anchors.verticalCenter: parent.verticalCenter
                text: line.modelData.text
            }
        }
    }
}
