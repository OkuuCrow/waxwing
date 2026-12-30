// Every keyboard shortcut in one place. KeysDialog.qml has the window.

import QtQuick
import qs.parts
import qs.session

WhileOpen {
    wanted: Shell.keysOpen
    KeysDialog {
        shown: Shell.keysOpen
        onDismissed: Shell.keysOpen = false
    }
}
