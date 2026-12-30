pragma Singleton

// Small helpers that several pages need.

import QtQuick
import Quickshell

Singleton {
    readonly property string home: Quickshell.env("HOME") || "/"
    readonly property string config: (Quickshell.env("XDG_CONFIG_HOME") || home + "/.config") + "/waxwing"

    // So the rule from the bar only starts once.
    property bool ruleStarted: false

    // 3 -> [0, 1, 2]. Lists use this as their model, so when one thing goes
    // away the others don't get made again and the keyboard stays put.
    function count(length) {
        return Array.from({ length: length }, (nothing, i) => i);
    }

    // "/home/me/x" -> "~/x"
    function short(path) {
        return path.startsWith(home + "/") ? "~" + path.slice(home.length) : path;
    }
}
