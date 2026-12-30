// Loads our fonts from the shell's own folder, in case they aren't
// installed on the system.

import QtQuick
import Quickshell

Scope {
    Files {}
    component Files: Item {
        FontLoader { source: "file://" + Quickshell.shellPath("../assets/fonts/AtkinsonHyperlegibleNext-Regular.ttf") }
        FontLoader { source: "file://" + Quickshell.shellPath("../assets/fonts/AtkinsonHyperlegibleNext-SemiBold.ttf") }
        FontLoader { source: "file://" + Quickshell.shellPath("../assets/fonts/AtkinsonHyperlegibleMono-Regular.ttf") }
        FontLoader { source: "file://" + Quickshell.shellPath("../assets/fonts/AtkinsonHyperlegibleMono-SemiBold.ttf") }
    }
}
