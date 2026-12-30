// A key combination. Press the button and then the keys, or type it.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.tokens
import qs.parts
import "KeyNames.js" as KeyNames

Row {
    id: control
    property string value: ""
    signal picked(string value)
    property bool listening: false
    spacing: Theme.s2

    onListeningChanged: {
        Pages.listening = listening;
        if (listening)
            catcher.forceActiveFocus();
    }
    onValueChanged: box.text = value
    Component.onDestruction: if (listening) Pages.listening = false

    // Asks niri to hand us keys it would normally use itself.
    ShortcutInhibitor {
        window: control.QsWindow.window
        enabled: control.listening
    }
    Item {
        id: catcher
        width: 0
        height: 0
        onActiveFocusChanged: if (!activeFocus) control.listening = false
        Keys.onPressed: event => {
            event.accepted = true;
            if (event.isAutoRepeat)
                return;
            const keys = KeyNames.fromEvent(event);
            if (keys === "")
                return;
            control.listening = false;
            button.forceActiveFocus();
            if (keys !== "Escape")
                control.picked(keys);
        }
    }
    Field {
        id: box
        width: control.width - button.width - control.spacing
        mono: true
        text: control.value
        hint: qsTr("Like Mod+Shift+K")
        label: qsTr("Keys")
        onEdited: text => control.picked(text.trim())
    }
    Btn {
        id: button
        text: control.listening ? qsTr("Press the keys now") : qsTr("Press keys")
        icon: "keyboard"
        onClicked: control.listening = !control.listening
    }
}
