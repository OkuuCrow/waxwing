.pragma library

// Reads the shortcuts out of data/binds.kdl. Each line looks like
//     Mod+T hotkey-overlay-title="Terminal" { spawn "waxwing" "terminal"; }
// and the groups start with a comment like "// ---- Windows".

const LINE = /^\s*([\w+]+)((?:\s+[\w-]+=(?:"[^"]*"|\S+))*)\s*\{\s*(.*?)\s*\}\s*(\/\/.*)?$/;

// Gives back [{ name, rows: [{ keys: ["Mod+T"], action, title }] }].
// skip(note, keys) says which lines to leave out.
function read(text, skip) {
    const groups = [];
    for (const line of text.split("\n")) {
        const header = line.match(/^\s*\/\/ ---- (.+)$/);
        if (header) {
            groups.push({ name: header[1].trim(), rows: [] });
            continue;
        }
        const parts = line.match(LINE);
        if (!parts || groups.length === 0 || skip(parts[4] ?? "", parts[1]))
            continue;
        addRow(groups[groups.length - 1].rows, {
            keys: [parts[1]],
            action: parts[3].replace(/;$/, ""),
            title: parts[2].match(/hotkey-overlay-title="([^"]*)"/)?.[1] ?? ""
        });
    }
    return groups.filter(group => group.rows.length > 0);
}

// Two shortcuts for the same thing share a row. So do 1 to 9.
function addRow(rows, row) {
    const same = rows.find(other => other.action === row.action);
    if (same) {
        same.keys.push(row.keys[0]);
        same.title = same.title || row.title;
        return;
    }
    const number = /\b[2-9]\b/;
    const start = rows.find(other => number.test(row.keys[0]) && other.keys[0].replace(/\b1( … 9)?$/, "") === row.keys[0].replace(/\b[2-9]$/, ""));
    if (start) {
        start.keys = [start.keys[0].replace(/\b1$/, "1 … 9")];
        return;
    }
    rows.push(row);
}

// "Mod+BracketLeft" -> ["Super", "["]
const NICE = {
    Mod: "Super", BracketLeft: "[", BracketRight: "]", Comma: ",", Period: ".", Slash: "/", Minus: "-", Equal: "=", Grave: "`",
    Left: "←", Right: "→", Up: "↑", Down: "↓", Page_Down: "PgDn", Page_Up: "PgUp", Escape: "Esc", Print: "Print",
    WheelScrollDown: "Scroll ↓", WheelScrollUp: "Scroll ↑", WheelScrollLeft: "Scroll ←", WheelScrollRight: "Scroll →",
    XF86AudioRaiseVolume: "Volume up", XF86AudioLowerVolume: "Volume down", XF86AudioMute: "Mute", XF86AudioMicMute: "Mic mute",
    XF86AudioPlay: "Play", XF86AudioPause: "Pause", XF86AudioNext: "Next", XF86AudioPrev: "Previous",
    XF86MonBrightnessUp: "Brightness up", XF86MonBrightnessDown: "Brightness down"
};
function caps(keys) {
    return keys.split("+").map(key => NICE[key] ?? key);
}

// If both start with the same keys, only the last one is worth showing:
// "Mod+H" next to "Mod+Left" becomes "H".
function shorter(keys, first) {
    const start = keys.slice(0, keys.lastIndexOf("+") + 1);
    const same = start !== "" && start === first.slice(0, first.lastIndexOf("+") + 1);
    return same ? keys.slice(start.length) : keys;
}
