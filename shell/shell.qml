//@ pragma UseQApplication
//@ pragma DropExpensiveFonts
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QSG_RENDER_LOOP=threaded

// The main part of the shell: the bar and everything that opens from it.
// The lock screen (lock.qml) and Settings (settings.qml) are separate
// programs, so a crash here can't touch them.

import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs.parts
import qs.tokens
import qs.bar
import qs.panels
import qs.notifications
import qs.launcher
import qs.osd
import qs.backdrop
import qs.desktop
import qs.session
import qs.keys
import qs.firstrun

ShellRoot {
    id: root
    Fonts {}

    // One bar on every screen. Wait for the settings so it doesn't jump.
    Variants {
        model: Daemon.ready ? Quickshell.screens : []
        Bar {}
    }
    Backdrop {}
    Panels {}
    NotificationPopups {}
    ScreenshotPreview {}
    Launcher {}
    Osd {}
    Ruler {}
    BreakScreen {}
    DesktopWidgets {}
    PowerMenu {}
    PolkitPrompt {}
    Idle {}
    KeysViewer {}
    FirstRun {}

    // Things the waxwing command and keyboard shortcuts ask for.
    Connections {
        target: Daemon
        function onShellAction(action, args) {
            switch (action) {
            case "panel":
                if (args[0] === "close")
                    Shell.closeAll();
                else if (args[0] === "open")
                    Shell.openPanel(args[1]);
                else
                    Shell.toggle(args[1], "");
                break;
            case "launcher": {
                const which = args[0] === "clipboard" || args[0] === "emoji" ? args[0] : "all";
                Shell.panel = "";
                Shell.launcher = Shell.launcher === which ? "" : which;
                break;
            }
            case "open-app": {
                const entry = Apps.entry(args[0]);
                if (entry)
                    Apps.launch(entry);
                else
                    Daemon.happened("error", { text: qsTr("There's no app called %1.").arg(args[0]) });
                break;
            }
            case "ruler":
                Shell.closeAll();
                Shell.ruler = !Shell.ruler;
                break;
            case "game":
                Shell.toggleGameMode();
                break;
            case "edit-desktop":
                Shell.closeAll();
                Shell.editingDesktop = !Shell.editingDesktop;
                break;
            case "keys":
                Shell.keysOpen = !Shell.keysOpen;
                break;
            case "power":
                Shell.powerMenu = !Shell.powerMenu;
                break;
            case "edit-bar":
                Shell.editingBar = !Shell.editingBar;
                break;
            case "media": {
                // The media keys go to whatever is playing.
                const players = Mpris.players.values;
                const player = players.find(p => p.isPlaying) ?? players[0];
                if (args[0] === "next")
                    player?.next();
                else if (args[0] === "previous")
                    player?.previous();
                else
                    player?.togglePlaying();
                break;
            }
            case "pin": {
                const pins = (Config.v["pins.apps"] ?? []).filter(id => Apps.entry(id));
                const id = pins[parseInt(args[0]) - 1];
                if (id)
                    Apps.focusOrLaunch(id);
                break;
            }
            }
        }
    }
}
