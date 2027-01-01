// Everything Waxwing can do that you can type in the launcher.
// "words" are other names people might try.

import QtQuick
import Quickshell
import qs.parts

QtObject {
    id: commands

    function settings(page) {
        Quickshell.execDetached(page ? ["waxwing", "settings", page] : ["waxwing", "settings"]);
    }
    function flip(key) {
        Daemon.set(key, !(Config.v[key] ?? false));
    }

    readonly property var actions: [
        { name: qsTr("Lock the screen"), icon: "lock", words: "lock away", run: () => Daemon.ask("lock") },
        { name: qsTr("Sleep"), icon: "sleep", words: "suspend", run: () => Daemon.ask("power", { what: "sleep" }) },
        // These ask first, so they open the power menu.
        { name: qsTr("Shut down"), icon: "power", words: "power off turn off", run: () => Shell.powerMenu = true },
        { name: qsTr("Restart"), icon: "restart", words: "reboot", run: () => Shell.powerMenu = true },
        { name: qsTr("Log out"), icon: "logout", words: "sign out leave exit", run: () => Shell.powerMenu = true },
        { name: qsTr("Change wallpaper"), icon: "image", words: "background picture", run: () => Shell.openPanel("wallpaper") },
        { name: qsTr("Next wallpaper"), icon: "next", words: "background picture change", run: () => Daemon.ask("wallpaper.next") },
        { name: qsTr("Light mode"), icon: "sun", words: "bright theme white", run: () => Daemon.set("colour.mode", "light") },
        { name: qsTr("Dark mode"), icon: "moon", words: "theme black night", run: () => Daemon.set("colour.mode", "dark") },
        { name: qsTr("Light by day, dark by night"), icon: "sun", words: "sunset theme auto mode", run: () => Daemon.set("colour.mode", "sunset") },
        { name: Config.v["notifications.dnd"] ? qsTr("Turn off Do Not Disturb") : qsTr("Turn on Do Not Disturb"), icon: "bell-off", words: "dnd quiet silence notifications", run: () => commands.flip("notifications.dnd") },
        { name: Daemon.nightlight ? qsTr("Turn off night light") : qsTr("Turn on night light"), icon: "nightlight", words: "warm blue light redshift", run: () => Daemon.ask("nightlight") },
        { name: Daemon.caffeine ? qsTr("Let the computer sleep again") : qsTr("Keep the computer awake"), icon: "coffee", words: "caffeine idle", run: () => Daemon.ask("caffeine") },
        // The launcher has to be gone before these look at the screen.
        { name: qsTr("Pick a colour from the screen"), icon: "picker", words: "color hex eyedropper", after: true, run: () => Daemon.ask("colour.pick") },
        { name: qsTr("Screenshot of an area"), icon: "screenshot", words: "capture snip print region", after: true, run: () => Daemon.ask("screenshot", { what: "area" }) },
        { name: qsTr("Screenshot of the screen"), icon: "screenshot", words: "capture print full", after: true, run: () => Daemon.ask("screenshot", { what: "screen" }) },
        { name: qsTr("Screenshot of the window"), icon: "screenshot", words: "capture print", after: true, run: () => Daemon.ask("screenshot", { what: "window" }) },
        { name: qsTr("Record an area"), icon: "record", words: "video capture screen gif", after: true, run: () => Daemon.ask("record.start", { what: "area" }) },
        { name: Daemon.recording ? qsTr("Stop recording") : qsTr("Record the screen"), icon: "record", words: "video capture", after: true, run: () => Daemon.ask(Daemon.recording ? "record.stop" : "record.start", { what: "screen" }) },
        { name: qsTr("Copy text from the screen"), icon: "text", words: "ocr read tesseract", after: true, run: () => Daemon.ask("capture.text", {}, Shell.sayCopied) },
        { name: qsTr("Read a QR code from the screen"), icon: "qr", words: "barcode scan", after: true, run: () => Daemon.ask("capture.code", {}, Shell.sayCopied) },
        { name: qsTr("Measure something on the screen"), icon: "ruler", words: "ruler pixels size", after: true, run: () => Shell.ruler = true },
        { name: qsTr("Notes"), icon: "note", words: "write text", run: () => Shell.openPanel("notes") },
        { name: qsTr("To-do list"), icon: "todo", words: "tasks reminders things", run: () => Shell.openPanel("todo") },
        { name: qsTr("Weather"), icon: "sun-cloud", words: "forecast rain temperature snow", run: () => Shell.openPanel("weather") },
        { name: qsTr("Focus candles"), icon: "candle", words: "pomodoro streak work study", run: () => Shell.openPanel("focus") },
        { name: qsTr("Take a break now"), icon: "eye", words: "rest eyes stretch", run: () => Daemon.ask("break.now") },
        { name: qsTr("Battery"), icon: "battery", words: "charge power health", run: () => Shell.openPanel("battery") },
        { name: Config.v["look.spin"] ? qsTr("Stop the 3D bird") : qsTr("Turn on the 3D bird"), icon: "bird", words: "spin logo turn", run: () => commands.flip("look.spin") },
        { name: qsTr("Look for updates"), icon: "download", words: "upgrade packages software", run: () => { Daemon.ask("updates.check"); Shell.openPanel("updates"); } },
        { name: qsTr("Drives"), icon: "usb", words: "usb stick eject card", run: () => Shell.openPanel("drives") },
        { name: qsTr("Phone"), icon: "phone", words: "kde connect ring send", run: () => Shell.openPanel("phone") },
        { name: qsTr("Screen time"), icon: "chart", words: "usage hours", run: () => Shell.openPanel("screentime") },
        { name: qsTr("Saved workspaces"), icon: "layout", words: "arrangement layout save restore", run: () => Shell.openPanel("arrangements") },
        { name: qsTr("Open the last closed app again"), icon: "undo", words: "reopen restore window", run: () => Daemon.ask("reopen") },
        { name: qsTr("Keep this window on every workspace"), icon: "pin", words: "sticky follow always", after: true, run: () => Daemon.ask("sticky") },
        { name: Daemon.gameMode ? qsTr("Turn off game mode") : qsTr("Turn on game mode"), icon: "game", words: "gaming performance vrr", run: () => Shell.toggleGameMode() },
        { name: qsTr("On-screen keyboard"), icon: "keyboard", words: "touch virtual", run: () => Daemon.ask("keyboard") },
        { name: qsTr("Change the desktop widgets"), icon: "edit", words: "clock note agenda", run: () => Shell.editingDesktop = true },
        { name: qsTr("Clipboard history"), icon: "clipboard", words: "copy paste", run: () => Shell.launcher = "clipboard" },
        { name: qsTr("Emoji"), icon: "emoji", words: "smiley symbols", run: () => Shell.launcher = "emoji" },
        { name: qsTr("Calendar"), icon: "calendar", words: "date month events", run: () => Shell.openPanel("calendar") },
        { name: qsTr("Notifications"), icon: "bell", words: "history messages", run: () => Shell.openPanel("notifications") },
        { name: qsTr("Surprise me with a new look"), icon: "dice", words: "random theme dice animations", run: () => Daemon.ask("look.surprise") },
        { name: qsTr("Undo the last look"), icon: "undo", words: "back theme", run: () => Daemon.ask("look.undo") },
        { name: qsTr("Pick a look"), icon: "star", words: "theme preset style", run: () => Quickshell.execDetached(["waxwing", "settings", "Looks"]) },
        { name: qsTr("Quick settings"), icon: "settings", words: "wifi bluetooth sound volume", run: () => Shell.openPanel("quick") },
        { name: qsTr("CPU, GPU and RAM"), icon: "cpu", words: "system monitor task manager memory temperature processes", run: () => Shell.openPanel("system") },
        { name: Daemon.timer ? qsTr("Stop the timer") : qsTr("Start a focus timer"), icon: "timer", words: "pomodoro candle", run: () => commands.focusTimer() },
        { name: qsTr("Terminal"), icon: "terminal", words: "console shell command line", run: () => Daemon.ask("terminal") },
        { name: qsTr("Files"), icon: "folder", words: "home folder browse", run: () => Daemon.ask("open", { path: Quickshell.env("HOME") }) },
        { name: qsTr("Show or hide the scratchpad"), icon: "window", words: "hidden windows", run: () => Daemon.ask("scratchpad.toggle") },
        { name: qsTr("Send window to the scratchpad"), icon: "window", words: "hide", run: () => Daemon.ask("scratchpad.send") },
        { name: qsTr("Every shortcut"), icon: "keyboard", words: "keys help hotkeys keybindings", run: () => Shell.keysOpen = true },
        { name: qsTr("Move things around on the bar"), icon: "edit", words: "edit bar widgets customize", run: () => Shell.editingBar = true },
        { name: qsTr("Forget which apps I use"), icon: "trash", words: "clear usage launcher history", run: () => Daemon.ask("usage.clear") },
        { name: qsTr("Settings"), icon: "settings", words: "preferences options control", run: () => commands.settings("") }
    ]

    // One for each page of the Settings app.
    readonly property var pages: [
        "Colour", "App colours", "Wallpaper", "Text and look", "Saved looks", "Bar", "Workspaces", "Pinned apps",
        "System readings", "Date and calendar", "Focus and breaks", "To-do list", "Forecast", "The bird", "Dancing bars", "Automations", "Backup", "Displays", "Windows", "Window rules", "Shortcuts", "Keyboard and touchpad",
        "Notifications", "Launcher", "Clipboard", "Capture", "Extras", "Lock and power", "Night light", "Accessibility", "Plugins", "Advanced", "About"
    ]
    readonly property var pageCommands: pages.map(page => ({
        name: qsTr("%1 settings").arg(page),
        icon: "settings",
        words: "",
        run: () => commands.settings(page)
    }))

    // Saved workspaces can be opened by name.
    property var arrangements: []
    readonly property bool open: Shell.launcher !== ""
    onOpenChanged: if (open) Daemon.ask("arrangement.list", {}, answer => arrangements = answer ?? [])
    readonly property var arrangementCommands: arrangements.map(one => ({
        name: qsTr("Open %1").arg(one.name),
        icon: "layout",
        words: "workspace arrangement",
        run: () => Daemon.ask("arrangement.open", { name: one.name })
    }))

    readonly property var list: actions.concat(arrangementCommands, pageCommands)

    function focusTimer() {
        if (Daemon.timer)
            Daemon.ask("timer.stop");
        else
            Daemon.ask("timer.start", { kind: "focus", seconds: (Config.v["calendar.focus_minutes"] ?? 25) * 60, label: "" });
    }
}
