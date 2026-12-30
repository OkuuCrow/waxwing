pragma Singleton

// Short way to read settings: Config.v["bar.height"]
// To change one: Daemon.set("bar.height", 40)

import QtQuick
import Quickshell

Singleton {
    readonly property var v: Daemon.config

    // Settings for one monitor can be different. This checks that first.
    function forScreen(screen, key) {
        const short = key.replace("bar.", "");
        const changes = (v["bar.monitor"] ?? {})[screen] ?? {};
        return changes[short] ?? v[key];
    }
}
