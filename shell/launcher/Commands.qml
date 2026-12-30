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
        { name: qsTr("Clipboard history"), icon: "clipboard", words: "copy paste", run: () => Shell.launcher = "clipboard" },
        { name: qsTr("Emoji"), icon: "emoji", words: "smiley symbols", run: () => Shell.launcher = "emoji" },
        { name: qsTr("Calendar"), icon: "calendar", words: "date month events", run: () => Shell.openPanel("calendar") },
        { name: qsTr("Notifications"), icon: "bell", words: "history messages", run: () => Shell.openPanel("notifications") },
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
        "System readings", "Date and calendar", "Displays", "Windows", "Window rules", "Shortcuts", "Keyboard and touchpad",
        "Notifications", "Launcher", "Clipboard", "Lock and power", "Night light", "Accessibility", "Plugins", "Advanced", "About"
    ]
    readonly property var pageCommands: pages.map(page => ({
        name: qsTr("%1 settings").arg(page),
        icon: "settings",
        words: "",
        run: () => commands.settings(page)
    }))

    readonly property var list: actions.concat(pageCommands)

    function focusTimer() {
        if (Daemon.timer)
            Daemon.ask("timer.stop");
        else
            Daemon.ask("timer.start", { kind: "focus", seconds: (Config.v["calendar.focus_minutes"] ?? 25) * 60, label: "" });
    }
}
