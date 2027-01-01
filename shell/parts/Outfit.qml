pragma Singleton

// What the bird wears today. "By itself" looks at the date, the season and
// whether music is playing.

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Singleton {
    readonly property string chosen: Config.v["look.outfit"] ?? "auto"
    readonly property bool music: Mpris.players.values.some(one => one.isPlaying)
    readonly property string name: chosen === "none" ? "" : chosen !== "auto" ? chosen : fitting(Shell.now, music)
    // These cover the flame, so it isn't drawn under them.
    readonly property bool hat: name === "party" || name === "santa"

    function fitting(date, music) {
        const month = date.getMonth() + 1;
        const day = date.getDate();
        const two = number => String(number).padStart(2, "0");
        if ((Config.v["calendar.birthday"] ?? "") === two(month) + "-" + two(day))
            return "party";
        if ((month === 12 && day === 31) || (month === 1 && day === 1))
            return "party";
        if (music)
            return "headphones";
        if (month === 12 && day >= 18 && day <= 26)
            return "santa";
        // Winter is in the middle of the year south of the equator.
        const south = (Config.v["colour.latitude"] || Config.v["weather.latitude"] || 0) < 0;
        const winter = south ? month >= 6 && month <= 8 : month === 12 || month <= 2;
        return winter ? "scarf" : "";
    }
}
