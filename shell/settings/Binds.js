// Reads niri shortcut files (KDL) well enough to list what's in them.
.pragma library
.import "KeyNames.js" as KeyNames

// Titles for actions that don't make sense if you just read their name.
const titles = {
    "consume-or-expel-window-left": "Move window into or out of the column on the left",
    "consume-or-expel-window-right": "Move window into or out of the column on the right",
    "consume-window-into-column": "Pull the next window into this column",
    "expel-window-from-column": "Push the bottom window out of this column",
    "toggle-column-tabbed-display": "Show this column as tabs",
    "toggle-window-floating": "Make window float, or stop",
    "switch-focus-between-floating-and-tiling": "Switch between floating and normal windows",
    "switch-preset-column-width": "Next column width",
    "switch-preset-column-width-back": "Previous column width",
    "switch-preset-window-height": "Next window height",
    "reset-window-height": "Normal window height",
    "maximize-column": "Make column full width",
    "maximize-window-to-edges": "Make window fill the screen",
    "expand-column-to-available-width": "Stretch column to the free space",
    "toggle-overview": "Overview",
    "screenshot": "Screenshot of an area",
    "screenshot-screen": "Screenshot of the screen",
    "screenshot-window": "Screenshot of the window",
    "set-dynamic-cast-monitor": "Share this monitor in the running screen share",
    "set-dynamic-cast-window": "Share this window in the running screen share",
    "clear-dynamic-cast-target": "Share nothing in the running screen share",
    "toggle-keyboard-shortcuts-inhibit": "Let an app use all shortcuts, or stop",
    "power-off-monitors": "Turn the screens off",
    "focus-panel-next": "Go to the next panel",
    "focus-panel-previous": "Go to the previous panel"
};
const ours = {
    "volume up": "Louder", "volume down": "Quieter", "volume mute": "Mute the sound", "volume mic-mute": "Mute the microphone",
    "media play-pause": "Play or pause", "media next": "Next track", "media previous": "Previous track",
    "brightness up": "Brighter", "brightness down": "Darker"
};

// The words of an action: 'spawn "waxwing" "pin" "3"' -> [spawn, waxwing, pin, 3]
function words(action) {
    return (action.match(/"(?:[^"\\]|\\.)*"|[^\s"]+/g) ?? []).map(word => word.replace(/^"|"$/g, ""));
}

function titleFor(action, known) {
    const parts = words(action);
    if (parts[0] === "spawn" && parts[1] === "waxwing" && parts[2] === "pin")
        return "Open pinned app " + parts[3];
    if (known[action])
        return known[action];
    if (parts[0] === "spawn" && parts[1] === "waxwing")
        return ours[parts.slice(2).join(" ")] ?? parts.slice(1).join(" ");
    if (parts[0] === "spawn-sh" && action.includes("orca"))
        return "Screen reader (Orca)";
    if (parts[0] === "spawn" || parts[0] === "spawn-sh")
        return "Run " + parts.slice(1).join(" ");
    if (titles[parts[0]])
        return titles[parts[0]];
    // "focus-column-left" -> "Focus column left"
    const text = parts[0].replace(/-/g, " ") + (parts.length > 1 ? " " + parts.slice(1).join(" ") : "");
    return text[0].toUpperCase() + text.slice(1);
}

// The command somebody could use to do the same thing from a terminal.
function commandFor(action) {
    const parts = words(action);
    if (parts[0] === "spawn-sh")
        return parts.slice(1).join(" ");
    if (parts[0] === "spawn")
        return parts.slice(1).join(" ");
    return "niri msg action " + parts.join(" ");
}

// Gives [{ keys, title, action, run, group }]. "newest" is false on niri
// before 26.12, which doesn't have a few of these.
function read(text, newest) {
    const found = [];
    const known = {};
    let group = "";
    let inside = false;
    for (const line of (text ?? "").split("\n")) {
        const heading = line.match(/^\s*\/\/ -+ (.+)$/);
        if (heading)
            group = heading[1].trim();
        if (/^\s*binds\s*\{/.test(line))
            inside = true;
        // Everything that's a shortcut has the form  Keys options { action; }
        const parts = line.replace(/^\s*binds\s*\{/, "").match(/^\s*([A-Za-z0-9_+]+)((?:\s+[a-z-]+=(?:"(?:[^"\\]|\\.)*"|\S+))*)\s*\{\s*(.+?);?\s*\}/);
        if (!inside || !parts || line.trim().startsWith("//"))
            continue;
        if (!newest && /\/\/ (26\.12|tap-super)$/.test(line))
            continue;
        let action = parts[3].trim();
        const release = action.match(/^release\s*\{\s*(.+?);?\s*$/);
        if (release)
            action = release[1];
        const title = parts[2].match(/hotkey-overlay-title="((?:[^"\\]|\\.)*)"/);
        if (title)
            known[action] = title[1];
        found.push({ keys: parts[1], action: action, group: group, tap: release !== null, tapSuper: line.includes("// tap-super") });
    }
    for (const bind of found) {
        bind.title = titleFor(bind.action, known);
        bind.run = commandFor(bind.action);
    }
    return found;
}
