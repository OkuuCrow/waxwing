//@ pragma UseQApplication
//@ pragma DropExpensiveFonts

// The lock screen. It's its own program, so a crash in the bar can't
// unlock anything. Start it with "waxwing lock".
//
// If this program dies, niri keeps the screen locked. The only thing that
// unlocks it is letIn from Auth.qml, which only gets sent when PAM says yes.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.parts
import qs.tokens
import "lock"

ShellRoot {
    id: root

    // A normal window for looking at the design. It never locks anything.
    readonly property bool preview: Quickshell.env("WAXWING_LOCK_TEST") === "1"
    property bool finished: false

    Fonts {}

    Auth {
        id: gate
        onLetIn: root.unlock()
    }

    Component.onCompleted: {
        // Changing a file must not restart a lock screen that's in use.
        Quickshell.watchFiles = false;
        if (preview)
            console.warn("This is a preview. The screen is NOT locked.");
        else if (gate.service !== "")
            lock.locked = true;
        else
            missingFile.start();
    }

    // Without a PAM file nobody could unlock, so don't lock. The exception is
    // when we came back after a crash: then the screen is locked already.
    Timer {
        id: missingFile
        interval: 1000
        onTriggered: {
            if (Daemon.locked) {
                lock.locked = true;
            } else {
                console.error("Not locking, because you couldn't unlock again. /etc/pam.d/waxwing is missing.");
                Qt.exit(1);
            }
        }
    }

    WlSessionLock {
        id: lock
        onSecureChanged: {
            root.tellDaemon();
            if (secure)
                gate.startFingerprint();
        }
        // The lock went away and it wasn't us. Something else may be locking
        // the screen. Stop with an error, so "waxwing lock" tries again.
        onLockStateChanged: {
            if (!locked && !root.finished) {
                console.error("niri ended the lock. Another lock screen may be running.");
                Qt.exit(1);
            }
        }
        WlSessionLockSurface {
            id: surface
            color: Theme.ground
            LockScreen {
                anchors.fill: parent
                auth: gate
                screenName: surface.screen?.name ?? ""
                covered: lock.secure
            }
        }
    }

    // ---- Telling the daemon, so it knows it's safe to sleep
    function tellDaemon() {
        if (lock.secure && Daemon.connected)
            Daemon.ask("locked", { on: true }, () => {});
    }
    Connections {
        target: Daemon
        function onConnectedChanged() {
            root.tellDaemon();
        }
    }

    function unlock() {
        finished = true;
        lock.locked = false;
        if (!preview)
            Daemon.ask("locked", { on: false }, () => {});
        leave.start();
    }
    // Gives the messages above a moment to go out.
    Timer {
        id: leave
        interval: 150
        onTriggered: Qt.quit()
    }

    LazyLoader {
        active: root.preview
        FloatingWindow {
            title: "Lock screen preview"
            implicitWidth: 1200
            implicitHeight: 700
            color: Theme.ground
            onClosed: Qt.quit()
            LockScreen {
                anchors.fill: parent
                auth: gate
                covered: true
            }
        }
    }
}
