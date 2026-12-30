// A short setup the first time you log in. Everything in it can be skipped,
// and "waxwing first-run" or Settings brings it back.

import QtQuick
import qs.parts
import qs.session

WhileOpen {
    id: setup
    property bool open: false
    wanted: open

    // Wait for the settings, or it would show up every time.
    readonly property bool needed: Daemon.ready && Config.v["firstrun.done"] === false
    onNeededChanged: if (needed) open = true

    readonly property Connections asked: Connections {
        target: Daemon
        function onShellAction(action) {
            if (action === "firstrun")
                setup.open = true;
        }
    }

    FirstRunDialog {
        shown: setup.open
        onFinished: {
            Daemon.set("firstrun.done", true);
            setup.open = false;
        }
    }
}
