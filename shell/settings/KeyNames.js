// Turns a key press into the name niri uses for it, like "Mod+Shift+Comma".
.pragma library

// Keys by their place on the keyboard. Shift changes what a key types ("2"
// becomes "@"), but niri wants to know which key it was.
const places = {
    10: "1", 11: "2", 12: "3", 13: "4", 14: "5", 15: "6", 16: "7", 17: "8", 18: "9", 19: "0",
    20: "Minus", 21: "Equal", 34: "BracketLeft", 35: "BracketRight", 47: "Semicolon", 48: "Apostrophe",
    49: "Grave", 51: "Backslash", 59: "Comma", 60: "Period", 61: "Slash", 94: "Less",
    24: "Q", 25: "W", 26: "E", 27: "R", 28: "T", 29: "Y", 30: "U", 31: "I", 32: "O", 33: "P",
    38: "A", 39: "S", 40: "D", 41: "F", 42: "G", 43: "H", 44: "J", 45: "K", 46: "L",
    52: "Z", 53: "X", 54: "C", 55: "V", 56: "B", 57: "N", 58: "M"
};

function special(key) {
    const names = {};
    names[Qt.Key_Space] = "Space";
    names[Qt.Key_Return] = "Return";
    names[Qt.Key_Enter] = "KP_Enter";
    names[Qt.Key_Tab] = "Tab";
    names[Qt.Key_Backtab] = "Tab";
    names[Qt.Key_Escape] = "Escape";
    names[Qt.Key_Backspace] = "BackSpace";
    names[Qt.Key_Delete] = "Delete";
    names[Qt.Key_Insert] = "Insert";
    names[Qt.Key_Home] = "Home";
    names[Qt.Key_End] = "End";
    names[Qt.Key_PageUp] = "Page_Up";
    names[Qt.Key_PageDown] = "Page_Down";
    names[Qt.Key_Left] = "Left";
    names[Qt.Key_Right] = "Right";
    names[Qt.Key_Up] = "Up";
    names[Qt.Key_Down] = "Down";
    names[Qt.Key_Print] = "Print";
    names[Qt.Key_Pause] = "Pause";
    names[Qt.Key_Menu] = "Menu";
    names[Qt.Key_VolumeUp] = "XF86AudioRaiseVolume";
    names[Qt.Key_VolumeDown] = "XF86AudioLowerVolume";
    names[Qt.Key_VolumeMute] = "XF86AudioMute";
    names[Qt.Key_MediaPlay] = "XF86AudioPlay";
    names[Qt.Key_MediaTogglePlayPause] = "XF86AudioPlay";
    names[Qt.Key_MediaNext] = "XF86AudioNext";
    names[Qt.Key_MediaPrevious] = "XF86AudioPrev";
    names[Qt.Key_Calculator] = "XF86Calculator";
    names[Qt.Key_HomePage] = "XF86HomePage";
    names[Qt.Key_LaunchMail] = "XF86Mail";
    return names[key] ?? "";
}

// Gives "" while only Shift, Ctrl and so on are down.
function fromEvent(event) {
    let name = special(event.key);
    if (name === "" && event.key >= Qt.Key_F1 && event.key <= Qt.Key_F24)
        name = "F" + (event.key - Qt.Key_F1 + 1);
    if (name === "" && event.key >= Qt.Key_A && event.key <= Qt.Key_Z)
        name = String.fromCharCode(event.key);
    if (name === "")
        name = places[event.nativeScanCode] ?? "";
    if (name === "")
        return "";
    let keys = "";
    if (event.modifiers & Qt.MetaModifier)
        keys += "Mod+";
    if (event.modifiers & Qt.ControlModifier)
        keys += "Ctrl+";
    if (event.modifiers & Qt.AltModifier)
        keys += "Alt+";
    if (event.modifiers & Qt.ShiftModifier)
        keys += "Shift+";
    return keys + name;
}

// The same keys always give the same text, so two can be compared.
// "Shift+Super+t" and "Mod+Shift+T" are the same.
function same(keys) {
    const other = { "super": "mod", "win": "mod", "control": "ctrl" };
    const parts = keys.toLowerCase().replace(/\s/g, "").split("+").map(part => other[part] ?? part);
    const last = parts.pop();
    return parts.sort().join("+") + "+" + last;
}

// "Mod+Page_Down" -> "Super + Page Down"
function nice(keys) {
    const names = {
        "Mod": "Super", "BracketLeft": "[", "BracketRight": "]", "Comma": ",", "Period": ".", "Slash": "/", "Minus": "-",
        "Equal": "=", "Grave": "`", "Semicolon": ";", "Apostrophe": "'", "Backslash": "\\", "Return": "Enter",
        "Left": "←", "Right": "→", "Up": "↑", "Down": "↓", "WheelScrollDown": "Wheel down", "WheelScrollUp": "Wheel up",
        "WheelScrollLeft": "Wheel left", "WheelScrollRight": "Wheel right",
        "XF86AudioRaiseVolume": "Volume up key", "XF86AudioLowerVolume": "Volume down key", "XF86AudioMute": "Mute key",
        "XF86AudioMicMute": "Mic mute key", "XF86AudioPlay": "Play key", "XF86AudioPause": "Pause key", "XF86AudioNext": "Next key",
        "XF86AudioPrev": "Previous key", "XF86MonBrightnessUp": "Brightness up key", "XF86MonBrightnessDown": "Brightness down key"
    };
    return keys.split("+").map(part => names[part] ?? part.replace(/^XF86/, "").replace("_", " ")).join(" + ");
}
