pragma Singleton

// Turns numbers into text the same way everywhere.

import QtQuick
import Quickshell

Singleton {
    // 1500000000 -> "1.4G"
    function size(bytes, digits) {
        if (bytes === null || bytes === undefined)
            return "";
        const units = ["B", "K", "M", "G", "T"];
        let i = 0;
        while (bytes >= 1000 && i < 4) {
            bytes /= 1024;
            i += 1;
        }
        return bytes.toFixed(i < 2 ? 0 : (digits ?? 1)) + units[i];
    }

    function speed(bytes) {
        return size(bytes ?? 0) + "/s";
    }

    function temp(celsius) {
        if (celsius === null || celsius === undefined)
            return "";
        const inF = Config.v["system.temperature"] === "f";
        return Math.round(inF ? celsius * 1.8 + 32 : celsius) + "°";
    }

    // 3725 -> "1:02:05", 65 -> "1:05"
    function clock(seconds) {
        seconds = Math.max(0, Math.round(seconds));
        const h = Math.floor(seconds / 3600);
        const m = Math.floor(seconds / 60) % 60;
        const s = String(seconds % 60).padStart(2, "0");
        return h > 0 ? h + ":" + String(m).padStart(2, "0") + ":" + s : m + ":" + s;
    }

    // 5400 -> "1 h 30 min"
    function length(seconds) {
        const h = Math.floor(seconds / 3600);
        const m = Math.round(seconds / 60) % 60;
        if (h === 0)
            return m + " min";
        return m === 0 ? h + " h" : h + " h " + m + " min";
    }

    readonly property bool hours24: {
        const choice = Config.v["clock.hours"] ?? "auto";
        if (choice !== "auto")
            return choice === "24";
        // If the normal short time has no AM or PM in it, it's 24 hour.
        return !Qt.locale().timeFormat(Locale.ShortFormat).toLowerCase().includes("a");
    }

    function time(date) {
        return Qt.formatTime(date, hours24 ? "HH:mm" : "h:mm AP");
    }

    // "5 min ago"
    function ago(seconds, now) {
        const gap = Math.max(0, now - seconds);
        if (gap < 60)
            return qsTr("now");
        if (gap < 3600)
            return qsTr("%1 min ago").arg(Math.floor(gap / 60));
        if (gap < 86400)
            return qsTr("%1 h ago").arg(Math.floor(gap / 3600));
        return qsTr("%1 d ago").arg(Math.floor(gap / 86400));
    }

    // Cuts the middle out of long text: "Very long na...e.txt"
    function middle(text, most) {
        if (text.length <= most)
            return text;
        const half = Math.floor((most - 1) / 2);
        return text.slice(0, half) + "…" + text.slice(-half);
    }
}
