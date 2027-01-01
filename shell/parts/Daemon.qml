pragma Singleton

// The connection to waxwingd. It keeps the newest version of everything the
// daemon tells us, and lets the rest of the shell ask it to do things.
// The messages are described in docs/protocol.md.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: daemon

    readonly property bool connected: socket.connected
    // True once we've been told everything there is to know.
    property bool ready: false

    // ---- The newest value of each topic
    property var hello: ({ niri: [0, 0], share: "" })
    property var config: ({})
    property var configInfo: ({ changed: [], problems: [] })
    property var palette: ({})
    property var wallpaper: ({ path: "", name: "" })
    property var niri: ({ running: false, workspaces: [], windows: [], casts: [], overview: false, layouts: null })
    property var outputs: ({})
    property var sensors: ({ cpu: {}, ram: {}, gpus: [], net: {}, disk: [] })
    property var clipboard: []
    property bool clipboardPrivate: false
    property var brightness: null
    property bool caffeine: false
    property bool nightlight: false
    property var timer: null
    property var scratchpad: []
    property bool locked: false
    property bool powerProfiles: false
    property var sticky: []             // windows that follow you around
    property var recording: null        // { since, gif } while the screen is recorded
    property var updates: null
    property var drives: []
    property var hotspot: null
    property bool keyboard: false       // the one on the screen
    property bool gameMode: false
    property var picked: []             // the last colours you picked
    property var todo: []
    property var weather: null
    property var candles: ({ today: 0, week: [], streak: 0, total: 0 })
    property var automations: []        // the names of the ones that are on right now

    // The parts of niri's state that get used the most.
    readonly property var windows: niri.windows ?? []
    readonly property var workspaces: (niri.workspaces ?? []).filter(w => w.name !== "scratchpad")
    readonly property var focusedWindow: windows.find(w => w.is_focused) ?? null
    readonly property var focusedWorkspace: workspaces.find(w => w.is_focused) ?? null
    readonly property string focusedOutput: focusedWorkspace?.output ?? ""

    // ---- Things that happen once
    signal shellAction(string action, var args)
    signal happened(string name, var data)

    // Which topic goes in which property above.
    readonly property var names: ({
        hello: "hello", config: "config", config_info: "configInfo", palette: "palette", wallpaper: "wallpaper",
        niri: "niri", outputs: "outputs", sensors: "sensors", clipboard: "clipboard", clipboard_private: "clipboardPrivate",
        brightness: "brightness", caffeine: "caffeine", nightlight: "nightlight", timer: "timer", scratchpad: "scratchpad", locked: "locked",
        power_profiles: "powerProfiles", sticky: "sticky", recording: "recording", updates: "updates", drives: "drives",
        hotspot: "hotspot", keyboard: "keyboard", game_mode: "gameMode", picked: "picked",
        todo: "todo", weather: "weather", candles: "candles", automations: "automations"
    })

    property int lastId: 1
    property var waiting: ({})

    // Asks the daemon to do something. The function gets (answer, error).
    // If you don't give a function, errors show up as a notice.
    function ask(cmd, args, whenDone) {
        if (!socket.connected) {
            if (whenDone)
                whenDone(null, "Waxwing's background service isn't running.");
            return;
        }
        lastId += 1;
        waiting[lastId] = whenDone ?? null;
        socket.write(JSON.stringify({ id: lastId, cmd: cmd, args: args ?? {} }) + "\n");
        socket.flush();
    }

    function set(key, value) {
        ask("set", { key: key, value: value });
    }

    // Runs a niri action, like niriDo("FocusWindow", { id: 3 }).
    function niriDo(action, args) {
        ask("niri", { action: action, args: args ?? {} });
    }

    function handle(line) {
        let message;
        try {
            message = JSON.parse(line);
        } catch (problem) {
            console.warn("The daemon sent something that isn't JSON:", line);
            return;
        }
        if (message.topic !== undefined) {
            const name = names[message.topic];
            if (name)
                daemon[name] = message.data;
        } else if (message.event !== undefined) {
            if (message.event === "ready")
                daemon.ready = true;
            else if (message.event === "shell")
                daemon.shellAction(message.data.action, message.data.args ?? []);
            else
                daemon.happened(message.event, message.data);
        } else {
            const whenDone = waiting[message.id];
            delete waiting[message.id];
            if (whenDone)
                whenDone(message.ok ? message.data : null, message.ok ? null : message.error);
            else if (!message.ok)
                daemon.happened("error", { text: message.error });
        }
    }

    Socket {
        id: socket
        path: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/waxwing/waxwingd.sock"
        parser: SplitParser {
            onRead: line => daemon.handle(line)
        }
        onConnectionStateChanged: {
            if (connected) {
                write('{"id":1,"cmd":"listen"}\n');
                flush();
            } else {
                daemon.waiting = {};
            }
        }
    }

    // Connect after everything is set up, or we'd miss the first message.
    Component.onCompleted: socket.connected = true

    // Keep trying if the daemon isn't there yet or got restarted.
    Timer {
        interval: 700
        repeat: true
        running: !socket.connected
        onTriggered: socket.connected = true
    }
}
