pragma Singleton

// Finds installed apps and matches windows to them.

import QtQuick
import Quickshell

Singleton {
    id: apps

    // The .desktop entry for a window's app_id, or null.
    function entry(appId) {
        if (!appId)
            return null;
        // Reading this makes the answer update when apps get installed.
        DesktopEntries.applications.values.length;
        return DesktopEntries.byId(appId) ?? DesktopEntries.heuristicLookup(appId);
    }

    function name(appId) {
        return entry(appId)?.name || appId || qsTr("Unknown app");
    }

    // An icon path that always works.
    function icon(appId) {
        return picture(entry(appId)?.icon || appId);
    }
    // The same for the name of an icon, or for a picture file.
    function picture(name) {
        if (name && name.startsWith("/"))
            return fileUrl(name);
        for (const one of [name, "application-x-executable"]) {
            const ours = themed(one);
            if (ours)
                return fileUrl(ours);
            if (one && Quickshell.hasThemeIcon(one))
                return Quickshell.iconPath(one);
        }
        // Not every icon theme has a picture for "some app", so draw one.
        return "data:image/svg+xml;utf8," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16"><g fill="none" stroke="#8a8d90" stroke-width="1.2">'
            + '<rect x="2" y="2.5" width="12" height="11" rx="2"/><path d="M2 6h12"/></g></svg>');
    }

    // ---- Icons from the theme you picked. Quickshell only reads the theme when
    // it starts, so the daemon finds them for us. We collect names for a
    // moment and ask for all of them together.
    readonly property string theme: Config.v["look.icon_theme"] ?? ""
    property var paths: ({})           // what we know: name -> file, or ""
    property var wanted: ({})
    onThemeChanged: paths = ({})
    function themed(name) {
        const path = paths[name ?? ""];
        if (!name || theme === "" || path !== undefined)
            return path ?? "";
        wanted[name] = true;
        Qt.callLater(askForIcons);
        return "";
    }
    function askForIcons() {
        const names = Object.keys(wanted);
        const from = theme;
        wanted = {};
        if (names.length === 0 || from === "")
            return;
        Daemon.ask("icons.find", { names: names }, answer => {
            if (answer && from === theme)
                paths = Object.assign({}, paths, answer);
        });
    }
    Connections {
        target: Daemon
        function onHappened(name) {
            if (name === "icons_changed")
                apps.paths = ({});
        }
    }

    function same(a, b) {
        a = (a ?? "").toLowerCase().replace(/\.desktop$/, "");
        b = (b ?? "").toLowerCase().replace(/\.desktop$/, "");
        return a !== "" && (a === b || a.split(".").pop() === b || b.split(".").pop() === a);
    }

    // All open windows of one app.
    function windowsOf(appId) {
        const startup = entry(appId)?.startupClass ?? "";
        return Daemon.windows.filter(w => same(w.app_id, appId) || (startup && same(w.app_id, startup)));
    }

    function launch(entry, action) {
        if (!entry)
            return;
        Daemon.ask("usage.add", { id: entry.id });
        if (action)
            action.execute();
        else if (entry.runInTerminal)
            Daemon.ask("terminal", { command: Array.from(entry.command) });
        else
            entry.execute();
    }

    // Goes to the app if it's open. Opens it if it isn't.
    function focusOrLaunch(appId) {
        const open = windowsOf(appId);
        if (open.length === 0) {
            launch(entry(appId));
            return;
        }
        const sorted = open.slice().sort((a, b) => a.id - b.id);
        const place = sorted.findIndex(w => w.is_focused);
        let next;
        if (place >= 0)
            next = sorted[(place + 1) % sorted.length];
        else
            next = open.slice().sort((a, b) => (b.focus_timestamp?.secs ?? 0) - (a.focus_timestamp?.secs ?? 0))[0];
        Daemon.niriDo("FocusWindow", { id: next.id });
    }

    // Turns a path into a file:// address that's safe for odd letters.
    function fileUrl(path) {
        return "file://" + path.split("/").map(encodeURIComponent).join("/");
    }

    // Opens the folder with the file chosen, if the file manager can do that.
    // If it can't, just opens the folder.
    function showFile(path) {
        const folder = path.slice(0, path.lastIndexOf("/")) || "/";
        const ask = 'dbus-send --session --print-reply --reply-timeout=2000 --dest=org.freedesktop.FileManager1 /org/freedesktop/FileManager1 '
            + 'org.freedesktop.FileManager1.ShowItems array:string:"$1" string:"" >/dev/null 2>&1 || xdg-open "$2"';
        Quickshell.execDetached(["sh", "-c", ask, "sh", fileUrl(path), folder]);
    }
}
