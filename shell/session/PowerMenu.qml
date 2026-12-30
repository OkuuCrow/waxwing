// Sleep, lock, log out, restart and shut down. PowerDialog.qml has the
// window itself.

import QtQuick
import qs.parts

WhileOpen {
    wanted: Shell.powerMenu
    PowerDialog {
        shown: Shell.powerMenu
        onDismissed: Shell.powerMenu = false
    }
}
