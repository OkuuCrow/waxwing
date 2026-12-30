pragma Singleton

// The list of installed plugins and which ones are on.

import QtQuick
import Quickshell

Singleton {
    id: plugins
    property var list: []
    // After a few crashes in a row the shell starts without any plugins.
    readonly property bool safeMode: Quickshell.env("WAXWING_SAFE_MODE") === "1"
    readonly property var enabled: Config.v["plugins.enabled"] ?? []
    onEnabledChanged: refresh()

    function refresh() {
        Daemon.ask("plugins.list", {}, answer => plugins.list = answer ?? []);
    }
    function turnOff(id) {
        Daemon.set("plugins.enabled", enabled.filter(other => other !== id));
    }
}
