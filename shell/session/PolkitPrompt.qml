// Asks for a password when a program needs more rights than you have.
// PolkitDialog.qml has the window itself.

import QtQuick
import Quickshell
import Quickshell.Services.Polkit

Scope {
    // If this can't register (no polkit, or another prompt is running
    // already), isActive just stays false and nothing shows up.
    PolkitAgent { id: agent }

    WhileOpen {
        wanted: agent.isActive
        PolkitDialog {
            shown: agent.isActive
            flow: agent.flow
        }
    }
}
