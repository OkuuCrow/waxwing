pragma Singleton

// The list of pages in Settings, and which one is open. It also knows every
// setting, because the daemon sends us the list ("schema").

import QtQuick
import Quickshell
import qs.parts

Singleton {
    id: pages

    // The page being shown, and the setting a search result pointed at.
    property string current: "Colour"
    property string wanted: ""
    signal pointedAt(string key)
    // Asks the page to scroll until all of this can be seen.
    signal scrollTo(var item)
    // True while waiting for a key combination, so our own keys stay out of it.
    property bool listening: false

    // Every setting from data/settings.json.
    property var schema: []

    // Pages with the same group number sit together in the list.
    // "file" is for special pages. The others only draw their settings.
    // "keys" says which settings belong to a page, if it isn't the normal way.
    readonly property var all: [
        { id: "Colour", title: qsTr("Colour"), group: 1, file: "ColourPage.qml" },
        { id: "App colours", title: qsTr("App colours"), group: 1, file: "AppColoursPage.qml", keys: ["colour.apps"], words: "theme gtk qt terminal connect" },
        { id: "Wallpaper", title: qsTr("Wallpaper"), group: 1, file: "WallpaperPage.qml", words: "picture background image" },
        { id: "Look", title: qsTr("Text and look"), group: 1, words: "font size theme" },
        { id: "Looks", title: qsTr("Saved looks"), group: 1, file: "LooksPage.qml", keys: [], words: "share export import save undo" },

        { id: "Bar", title: qsTr("Bar"), group: 2, file: "BarPage.qml", words: "panel widgets layout" },
        { id: "Workspaces", title: qsTr("Workspaces"), group: 2, words: "virtual desktops candles" },
        { id: "Pinned apps", title: qsTr("Pinned apps"), group: 2, file: "PinsPage.qml", words: "dock taskbar favourites" },
        { id: "System readings", title: qsTr("System readings"), group: 2, words: "cpu gpu ram temperature" },
        { id: "Date and calendar", title: qsTr("Date and calendar"), group: 2, words: "clock time events" },

        { id: "Displays", title: qsTr("Displays"), group: 3, file: "DisplaysPage.qml", keys: ["displays.saved"], words: "monitor screen resolution refresh rate scale rotate vrr" },
        { id: "Windows", title: qsTr("Windows"), group: 3, words: "gaps border corners" },
        { id: "Rules", title: qsTr("Window rules"), group: 3, file: "RulesPage.qml", keys: ["windows.rules"], words: "floating workspace opacity" },
        { id: "Shortcuts", title: qsTr("Shortcuts"), group: 3, file: "ShortcutsPage.qml", keys: ["windows.shortcuts"], words: "keys keyboard binds hotkeys" },
        { id: "Keyboard and touchpad", title: qsTr("Keyboard and touchpad"), group: 3, words: "input layout mouse" },

        { id: "Notifications", title: qsTr("Notifications"), group: 4, words: "do not disturb quiet" },
        { id: "Launcher", title: qsTr("Launcher"), group: 4, words: "search" },
        { id: "Clipboard", title: qsTr("Clipboard"), group: 4, words: "copy paste history" },
        { id: "Lock and power", title: qsTr("Lock and power"), group: 4, words: "sleep idle screen off battery" },
        { id: "Night light", title: qsTr("Night light"), group: 4, words: "warm blue" },

        { id: "Accessibility", title: qsTr("Accessibility"), group: 5, file: "AccessibilityPage.qml", keys: ["look.text_scale", "colour.high_contrast", "look.big_targets", "look.motion"], words: "screen reader orca contrast large" },
        { id: "Plugins", title: qsTr("Plugins"), group: 5, file: "PluginsPage.qml", keys: ["plugins.enabled"], words: "extensions addons" },
        { id: "Advanced", title: qsTr("Advanced"), group: 5, file: "AdvancedPage.qml", keys: ["widgets.script", "hooks", "launcher.web", "tokens"], words: "script widgets hooks web searches tokens" },
        { id: "About", title: qsTr("About"), group: 5, file: "AboutPage.qml", keys: [], words: "version licence credits" }
    ]

    function page(id) {
        return all.find(page => page.id === id) ?? all[0];
    }

    // Opens a page. If you give a setting too, it gets pointed out.
    function open(id, key) {
        wanted = key ?? "";
        current = page(id).id;
        if (wanted)
            Qt.callLater(() => pages.pointedAt(pages.wanted));
    }

    // Finds a page from what somebody typed, like "rules" or "Window rules".
    function openNamed(name) {
        const text = name.trim().toLowerCase();
        const found = all.find(page => page.id.toLowerCase() === text || page.title.toLowerCase() === text);
        if (found)
            open(found.id);
    }

    // ---- Settings
    function info(key) {
        return schema.find(item => item.key === key) ?? null;
    }

    // Which page a setting is on. Accessibility only borrows from other pages.
    function homeOf(item) {
        const owner = all.find(page => page.keys?.includes(item.key) && page.id !== "Accessibility");
        return owner ? owner.id : item.page;
    }

    // Names of the settings on a page.
    function keysOn(id) {
        const chosen = page(id).keys;
        return chosen ?? schema.filter(item => homeOf(item) === id).map(item => item.key);
    }

    function changed(key) {
        return (Daemon.configInfo.changed ?? []).includes(key);
    }
    function changedOn(id) {
        return keysOn(id).filter(key => changed(key));
    }
    function resetPage(id) {
        for (const key of changedOn(id))
            Daemon.ask("reset", { key: key });
    }

    // Some settings do nothing unless another one is set a certain way.
    function applies(key) {
        if (key === wanted)
            return true;
        const v = Config.v;
        const source = v["colour.source"];
        switch (key) {
        case "colour.picked":
            return source === "picked";
        case "colour.palette":
            return source === "palette";
        case "colour.swatch":
        case "colour.pinned":
            return source === "wallpaper";
        case "colour.strength":
        case "colour.high_contrast":
        case "colour.mode":
            return source !== "palette";
        case "colour.sunrise":
        case "colour.sunset":
        case "colour.latitude":
        case "colour.longitude":
            return source !== "palette" && v["colour.mode"] === "sunset";
        case "wallpaper.slideshow_minutes":
            return v["wallpaper.slideshow"] === true;
        }
        return true;
    }

    // ---- Search. Titles that match come before help text that matches.
    function search(text) {
        const words = text.toLowerCase().split(/\s+/).filter(word => word !== "");
        if (words.length === 0)
            return [];
        const found = [];
        function add(result, name, rest) {
            const both = (name + " " + rest).toLowerCase();
            if (!words.every(word => both.includes(word)))
                return;
            const inName = words.every(word => name.toLowerCase().includes(word));
            const atStart = name.toLowerCase().startsWith(words[0]);
            result.score = (inName ? 2 : 0) + (atStart ? 1 : 0) + (result.key ? 0 : 0.5);
            found.push(result);
        }
        for (const one of all)
            add({ page: one.id, key: "", title: one.title, detail: qsTr("Page") }, one.title, one.id + " " + (one.words ?? ""));
        for (const item of schema) {
            if (item.key === "firstrun.done")
                continue;
            const home = page(homeOf(item));
            const options = (item.options ?? []).map(option => option.label).join(" ");
            add({ page: home.id, key: item.key, title: item.label, detail: home.title }, item.label, home.title + " " + item.help + " " + item.key + " " + options);
        }
        return found.sort((a, b) => b.score - a.score).slice(0, 40);
    }

    // Get the list of settings, and again if the daemon restarts.
    readonly property bool ready: Daemon.ready
    readonly property bool connected: Daemon.connected
    onReadyChanged: load()
    onConnectedChanged: load()
    Component.onCompleted: load()
    function load() {
        if (ready && connected)
            Daemon.ask("schema", {}, answer => pages.schema = answer ?? []);
    }
}
