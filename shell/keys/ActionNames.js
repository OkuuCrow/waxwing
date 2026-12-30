// What each niri action does, in normal words. If one isn't in here, its
// niri name gets shown, like "Focus tiling".

const NAMES = {
    "toggle-overview": qsTr("See every window (overview)"),
    "close-window": qsTr("Close window"),
    "focus-column-left": qsTr("Go left"),
    "focus-column-right": qsTr("Go right"),
    "focus-window-down": qsTr("Go down in the column"),
    "focus-window-up": qsTr("Go up in the column"),
    "move-column-left": qsTr("Move column left"),
    "move-column-right": qsTr("Move column right"),
    "move-window-down": qsTr("Move window down"),
    "move-window-up": qsTr("Move window up"),
    "focus-column-first": qsTr("Go to the first column"),
    "focus-column-last": qsTr("Go to the last column"),
    "move-column-to-first": qsTr("Make column the first"),
    "move-column-to-last": qsTr("Make column the last"),
    "consume-or-expel-window-left": qsTr("Join or leave the column on the left"),
    "consume-or-expel-window-right": qsTr("Join or leave the column on the right"),
    "consume-window-into-column": qsTr("Pull the next window into this column"),
    "expel-window-from-column": qsTr("Push the bottom window out"),
    "toggle-column-tabbed-display": qsTr("Show the column as tabs"),
    "toggle-window-floating": qsTr("Float or tile window"),
    "switch-focus-between-floating-and-tiling": qsTr("Go between floating and tiled"),
    "switch-preset-column-width": qsTr("Next width"),
    "switch-preset-column-width-back": qsTr("Previous width"),
    "switch-preset-window-height": qsTr("Next height"),
    "reset-window-height": qsTr("Normal height"),
    "maximize-column": qsTr("Maximize column"),
    "fullscreen-window": qsTr("Fullscreen"),
    "maximize-window-to-edges": qsTr("Fill the screen, keep the bar"),
    "expand-column-to-available-width": qsTr("Use up the free space"),
    "center-column": qsTr("Center column"),
    "center-visible-columns": qsTr("Center every visible column"),
    'set-column-width "-10%"': qsTr("Narrower"),
    'set-column-width "+10%"': qsTr("Wider"),
    'set-window-height "-10%"': qsTr("Shorter"),
    'set-window-height "+10%"': qsTr("Taller"),
    "focus-workspace-down": qsTr("Next workspace"),
    "focus-workspace-up": qsTr("Previous workspace"),
    "focus-workspace-previous": qsTr("Back to the last used workspace"),
    "move-column-to-workspace-down": qsTr("Move column to the next workspace"),
    "move-column-to-workspace-up": qsTr("Move column to the previous workspace"),
    "move-column-to-new-workspace-below": qsTr("Move column to a new workspace below"),
    "move-column-to-new-workspace-above": qsTr("Move column to a new workspace above"),
    "move-workspace-down": qsTr("Move workspace down"),
    "move-workspace-up": qsTr("Move workspace up"),
    "focus-workspace 1": qsTr("Go to workspace 1 to 9"),
    "move-column-to-workspace 1": qsTr("Move column to workspace 1 to 9"),
    "focus-monitor-left": qsTr("Go to the monitor on the left"),
    "focus-monitor-right": qsTr("Go to the monitor on the right"),
    "focus-monitor-down": qsTr("Go to the monitor below"),
    "focus-monitor-up": qsTr("Go to the monitor above"),
    "move-column-to-monitor-left": qsTr("Move column to the left monitor"),
    "move-column-to-monitor-right": qsTr("Move column to the right monitor"),
    "move-column-to-monitor-down": qsTr("Move column to the monitor below"),
    "move-column-to-monitor-up": qsTr("Move column to the monitor above"),
    "power-off-monitors": qsTr("Turn the screens off"),
    "screenshot": qsTr("Screenshot of an area"),
    "screenshot-screen": qsTr("Screenshot of the screen"),
    "screenshot-window": qsTr("Screenshot of the window"),
    "set-dynamic-cast-monitor": qsTr("Share this monitor"),
    "set-dynamic-cast-window": qsTr("Share this window"),
    "clear-dynamic-cast-target": qsTr("Share nothing"),
    "toggle-keyboard-shortcuts-inhibit": qsTr("Give shortcuts back to Waxwing"),
    "focus-panel-next": qsTr("Go to the bar and panels"),
    "focus-panel-previous": qsTr("Go to the bar and panels, backwards"),
    'spawn-sh "pkill orca || exec orca"': qsTr("Screen reader on or off"),
    'spawn "waxwing" "volume" "up"': qsTr("Louder"),
    'spawn "waxwing" "volume" "down"': qsTr("Quieter"),
    'spawn "waxwing" "volume" "mute"': qsTr("Sound on or off"),
    'spawn "waxwing" "volume" "mic-mute"': qsTr("Microphone on or off"),
    'spawn "waxwing" "media" "play-pause"': qsTr("Play or pause"),
    'spawn "waxwing" "media" "next"': qsTr("Next song"),
    'spawn "waxwing" "media" "previous"': qsTr("Previous song"),
    'spawn "waxwing" "brightness" "up"': qsTr("Brighter"),
    'spawn "waxwing" "brightness" "down"': qsTr("Darker")
};

function name(row) {
    if (row.title)
        return row.title;
    const tap = row.action.match(/^release \{ (.+?);? *\}?;?$/);
    const action = tap ? tap[1] : row.action;
    if (NAMES[action])
        return NAMES[action];
    // "focus-tiling" -> "Focus tiling"
    const words = action.replace(/^spawn(-sh)? /, "").replace(/"/g, "").replace(/-/g, " ");
    return words.charAt(0).toUpperCase() + words.slice(1);
}
