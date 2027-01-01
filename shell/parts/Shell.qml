pragma Singleton

// Remembers what's open right now, so any part of the shell can open or
// close a panel without knowing about the others.

import QtQuick
import Quickshell

Singleton {
    id: shell

    // ---- Panels that hang from the bar
    property string panel: ""
    property string panelScreen: ""
    // Extra information for the panel, like which tray icon was clicked.
    property var panelInfo: null

    // ---- Other things that can be open
    property string launcher: ""        // "", "all", "clipboard" or "emoji"
    property bool powerMenu: false
    property bool keysOpen: false
    property bool editingBar: false
    property bool ruler: false
    property bool editingDesktop: false

    // Bar widgets put themselves in here so panels know where to hang.
    // The name is screen + "/" + panel.
    property var anchors: ({})

    // The bird hops when something happens.
    signal hopped
    function hop() {
        hopped();
    }

    function focusedScreen() {
        return Daemon.focusedOutput || (Quickshell.screens[0]?.name ?? "");
    }

    function toggle(name, screen, info) {
        const where = screen || focusedScreen();
        if (panel === name && panelScreen === where) {
            panel = "";
            return;
        }
        launcher = "";
        panelInfo = info ?? null;
        panelScreen = where;
        panel = name;
    }

    function openPanel(name) {
        if (panel !== name)
            toggle(name, "", null);
    }

    function closeAll() {
        panel = "";
        launcher = "";
        powerMenu = false;
        keysOpen = false;
    }

    // ---- Small helpers for things the daemon did
    // Says what was copied from the screen, or why it didn't work.
    function sayCopied(text, error) {
        if (error)
            Daemon.happened("error", { text: error });
        else
            Daemon.happened("copied", { text: text });
    }
    function toggleGameMode() {
        const on = !Daemon.gameMode;
        Daemon.ask("game", { on: on }, (changes, error) => {
            if (error)
                Daemon.happened("error", { text: error });
            else
                Daemon.happened("game", { on: on, changes: changes ?? [] });
        });
    }

    // ---- Do Not Disturb. It can be on for a few different reasons.
    property date now: new Date()
    Timer {
        interval: 20000
        running: true
        repeat: true
        onTriggered: shell.now = new Date()
    }
    readonly property bool sharing: (Daemon.niri.casts ?? []).some(cast => cast.is_active)
    readonly property bool fullscreen: {
        const w = Daemon.focusedWindow;
        const out = Daemon.outputs[Daemon.focusedOutput]?.logical;
        if (!w || !out || w.is_floating)
            return false;
        return w.layout.window_size[0] >= out.width && w.layout.window_size[1] >= out.height;
    }
    readonly property bool scheduled: {
        const from = Config.v["notifications.dnd_from"] ?? "";
        const to = Config.v["notifications.dnd_to"] ?? "";
        if (!from.includes(":") || !to.includes(":"))
            return false;
        const time = Qt.formatTime(now, "HH:mm");
        // "22:00" to "07:00" goes past midnight.
        return from <= to ? (time >= from && time < to) : (time >= from || time < to);
    }
    readonly property bool dnd: (Config.v["notifications.dnd"] ?? false) || scheduled
        || (sharing && (Config.v["notifications.dnd_sharing"] ?? true))
        || (fullscreen && (Config.v["notifications.dnd_fullscreen"] ?? true))
        || (focusing && (Config.v["focus.quiet"] ?? true))
    readonly property bool focusing: Daemon.timer?.kind === "focus"
}
