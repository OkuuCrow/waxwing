// Finds everything for the launcher and puts it in order.
//
// Apps, windows and commands are looked up right here, so they show up as
// you type. Files, sums and settings come from the daemon a moment later and
// only ever go below the row you're on, so nothing moves under you.
//
// A row looks like this:
// { key, title, detail, icon or image, points, run(), more: [actions], appId }

import QtQuick
import Quickshell
import qs.parts
import "Match.js" as Match

Scope {
    id: finder

    property string text: ""
    property var rows: []
    // The same rows by key, so the list can look them up.
    property var byKey: ({})
    property int current: 0
    readonly property var row: rows[current] ?? null
    // The row whose actions are showing instead of the results, or null.
    property var actionsOf: null
    // True until the daemon has answered for this text.
    property bool looking: false

    property var usage: ({})
    property int search: 0          // goes up with every search
    readonly property int most: 40  // rows, counting the ones you scroll to

    Commands { id: commands }

    function start() {
        text = "";
        actionsOf = null;
        refresh();
        Daemon.ask("usage", {}, answer => {
            // Emoji are counted in there too, but they aren't apps.
            const apps = answer ?? {};
            for (const id of Object.keys(apps)) {
                if (id.startsWith("emoji "))
                    delete apps[id];
            }
            finder.usage = apps;
            // Don't change the order if you've already started.
            if (finder.text === "" && finder.current === 0 && !finder.actionsOf)
                finder.refresh();
        });
    }

    onTextChanged: refresh()

    function show(list, place) {
        const map = {};
        for (const one of list)
            map[one.key] = one;
        byKey = map;
        rows = list;
        current = Math.max(0, Math.min(place, list.length - 1));
    }

    function refresh() {
        search += 1;
        if (actionsOf) {
            const words = text.trim();
            show(actionsOf.more.filter(one => words === "" || Match.points(one.title, words) > 0), 0);
            return;
        }
        const typed = text.trim();
        if (typed === "") {
            looking = false;
            show(favourites(), 0);
            return;
        }

        const found = [].concat(webRows(text), todoRows(typed), appRows(typed), windowRows(typed), commandRows(typed), settingRows(typed));
        // Keep late results from the last letter if they still fit, or they'd
        // blink every time you type.
        const kept = rows.filter(one => one.late && Match.points(one.title, typed) > 0);
        show(inOrder(found.concat(kept)).slice(0, most), 0);

        looking = true;
        const mine = search;
        Daemon.ask("search", { text: typed }, answer => {
            if (mine === finder.search)
                finder.addLate(answer ?? []);
        });
    }

    function inOrder(list) {
        return list.sort((a, b) => b.points - a.points);
    }

    // Adds what the daemon found under the row you're on.
    function addLate(answers) {
        looking = false;
        const late = answers.map(one => lateRow(one)).filter(one => one !== null);
        const above = rows.slice(0, current + 1);
        const known = above.map(one => one.key);
        const below = rows.slice(current + 1).filter(one => !one.late).concat(late).filter(one => !known.includes(one.key));
        const all = above.concat(inOrder(below)).slice(0, most);
        show(all.length > 0 ? all : webOffers(), current);
    }

    // ---- Moving around
    function move(steps) {
        if (rows.length > 0)
            current = Math.max(0, Math.min(rows.length - 1, current + steps));
    }
    function openActions() {
        if (!row || actionsOf || (row.more ?? []).length === 0)
            return false;
        actionsOf = row;
        text = "";
        refresh();
        return true;
    }
    function closeActions() {
        actionsOf = null;
        text = "";
        refresh();
    }

    // ---- Apps
    // Up to 25 extra points for apps you use a lot.
    readonly property real mostUsed: Math.max(1, ...Object.values(usage))
    function habit(id) {
        return (usage[id] ?? 0) / mostUsed * 25;
    }

    function favourites() {
        const pins = Config.v["pins.apps"] ?? [];
        const list = DesktopEntries.applications.values.map(entry => {
            return appRow(entry, habit(entry.id) + (pins.includes(entry.id) ? 1 : 0));
        });
        list.sort((a, b) => b.points - a.points || a.title.localeCompare(b.title));
        return list.slice(0, Config.v["launcher.max_results"] ?? 9);
    }

    function appRow(entry, points) {
        const pins = Config.v["pins.apps"] ?? [];
        const pinned = pins.some(id => Apps.same(id, entry.id));
        const more = [
            action(qsTr("Open"), "play", () => Apps.launch(entry)),
            action(qsTr("Open on a new workspace"), "workspace", () => finder.onNewWorkspace(() => Apps.launch(entry)))
        ];
        for (const one of entry.actions)
            more.push(action(one.name, "star", () => Apps.launch(entry, one)));
        if (pinned)
            more.push(action(qsTr("Unpin from the bar"), "unpin", () => Daemon.set("pins.apps", pins.filter(id => !Apps.same(id, entry.id)))));
        else
            more.push(action(qsTr("Pin to the bar"), "pin", () => Daemon.set("pins.apps", pins.concat([entry.id]))));
        return {
            key: "app:" + entry.id,
            title: entry.name,
            detail: entry.genericName && entry.genericName !== entry.name ? entry.genericName : "",
            image: Apps.picture(entry.icon || entry.id),
            points: points,
            appId: entry.id,
            run: () => Apps.launch(entry),
            more: more
        };
    }

    function appRows(typed) {
        const list = [];
        for (const entry of DesktopEntries.applications.values) {
            const score = Math.max(
                Match.points(entry.name, typed),
                Match.points(entry.genericName, typed, true) * 0.8,
                Match.best(entry.keywords, typed) * 0.7);
            if (score > 0)
                list.push(appRow(entry, score + habit(entry.id)));
            // An app's own actions, like "New private window".
            if (typed.length < 3)
                continue;
            for (const one of entry.actions) {
                const points = Match.points(one.name + " " + entry.name, typed) * 0.6;
                if (points >= 25) {
                    list.push({
                        key: "action:" + entry.id + ":" + one.id,
                        title: one.name,
                        detail: entry.name,
                        image: Apps.picture(entry.icon || entry.id),
                        points: points,
                        run: () => Apps.launch(entry, one),
                        more: []
                    });
                }
            }
        }
        return list;
    }

    // ---- Open windows
    function windowRows(typed) {
        const list = [];
        for (const w of Daemon.windows) {
            const app = Apps.name(w.app_id);
            const score = Math.max(Match.points(w.title, typed) * 0.9, Match.points(app, typed) * 0.85);
            if (score === 0)
                continue;
            const space = Daemon.workspaces.find(one => one.id === w.workspace_id);
            const go = () => Daemon.niriDo("FocusWindow", { id: w.id });
            list.push({
                key: "window:" + w.id,
                title: w.title || app,
                detail: (w.title && w.title !== app ? app + ", " : "") + (space ? qsTr("workspace %1").arg(space.name || space.idx) : qsTr("scratchpad")),
                image: Apps.icon(w.app_id),
                points: score,
                run: go,
                more: [
                    action(qsTr("Go to it"), "window", go),
                    action(qsTr("Move to a new workspace"), "workspace", () => finder.moveToNewWorkspace(w.id)),
                    action(qsTr("Send to the scratchpad"), "eye-off", () => Daemon.ask("scratchpad.send", { id: w.id })),
                    action(qsTr("Close"), "close", () => Daemon.niriDo("CloseWindow", { id: w.id }))
                ]
            });
        }
        return list;
    }

    // ---- Things Waxwing can do
    function commandRows(typed) {
        const list = [];
        for (const one of commands.list) {
            const score = Math.max(Match.points(one.name, typed) * 0.85, Match.points(one.words, typed, true) * 0.6);
            if (score >= 25)
                list.push({ key: "do:" + one.name, title: one.name, detail: "", icon: one.icon, points: score, run: one.run, after: one.after, more: [] });
        }
        return list;
    }

    // ---- Single settings, like "Space between windows"
    property var settings: []
    readonly property bool ready: Daemon.ready
    onReadyChanged: if (ready) Daemon.ask("schema", {}, answer => settings = answer ?? [])
    function settingRows(typed) {
        const list = [];
        for (const one of settings) {
            // The key has useful words too, like "gaps" in windows.gaps.
            const score = Math.max(Match.points(one.label, typed, true), Match.points(one.key, typed, true)) * 0.5;
            if (score >= 25)
                list.push({ key: "setting:" + one.key, title: one.label, detail: qsTr("%1 settings").arg(one.page), icon: "settings", points: score, run: () => commands.settings(one.page), more: [] });
        }
        return list;
    }

    // ---- "todo buy milk tomorrow" puts it on the list
    function todoRows(typed) {
        const match = typed.match(/^(?:todo|to-do|remind me to|remember to)\s+(.+)$/i);
        if (!match)
            return [];
        return [{ key: "todo", title: qsTr("Add \"%1\" to the list").arg(match[1]), detail: qsTr("To-do list"), icon: "todo", points: 190, run: () => Daemon.ask("todo.add", { text: match[1] }, (answer, error) => Daemon.happened(error ? "error" : "todo_added", error ? { text: error } : answer)), more: [] }];
    }

    // ---- Web searches: "w cats"
    function webRow(site, words, points) {
        const link = site.url.replace("%s", encodeURIComponent(words));
        const open = () => Daemon.ask("open", { path: link });
        return {
            key: "web:" + site.key,
            title: qsTr("Search %1 for %2").arg(site.name).arg(words),
            detail: "",
            icon: "globe",
            points: points,
            run: open,
            more: [action(qsTr("Search"), "search", open), action(qsTr("Copy the link"), "link", () => Daemon.ask("copy", { text: link }))]
        };
    }
    function webRows(typed) {
        const space = typed.indexOf(" ");
        const words = typed.slice(space + 1).trim();
        if (space < 1 || words === "")
            return [];
        const site = (Config.v["launcher.web"] ?? []).find(one => one.key === typed.slice(0, space).toLowerCase());
        return site ? [webRow(site, words, 200)] : [];
    }
    // When nothing else was found, offer to look on the web.
    function webOffers() {
        return (Config.v["launcher.web"] ?? []).map(site => webRow(site, text.trim(), 1));
    }

    // ---- What the daemon found
    function lateRow(found) {
        const copy = text => () => Daemon.ask("copy", { text: text });
        const row = { late: true, detail: "" };
        switch (found.kind) {
        case "answer":
            row.key = "answer";
            row.title = found.text;
            row.detail = found.from;
            row.icon = "calculator";
            row.points = 150;
            row.run = copy(found.text);
            row.more = [action(qsTr("Copy the answer"), "copy", copy(found.text)), action(qsTr("Copy the question too"), "copy", copy(found.from + " = " + found.text))];
            return row;
        case "file":
            row.key = "file:" + found.path;
            row.title = found.name;
            row.detail = found.place;
            row.icon = found.folder ? "folder" : "file";
            row.points = Match.points(found.name, text) * 0.55;
            row.run = () => Daemon.ask("open", { path: found.path });
            row.more = [
                action(qsTr("Open"), "play", row.run),
                action(qsTr("Show in its folder"), "folder", () => Apps.showFile(found.path)),
                action(qsTr("Copy the path"), "copy", copy(found.path))
            ];
            return row;
        case "ssh":
            row.key = "ssh:" + found.name;
            row.title = found.name;
            row.detail = "SSH";
            row.icon = "terminal";
            row.points = 60;
            row.run = () => Daemon.ask("terminal", { command: ["ssh", "--", found.name] });
            row.more = [action(qsTr("Connect"), "terminal", row.run), action(qsTr("Copy the name"), "copy", copy(found.name))];
            return row;
        case "emoji":
            row.key = "emoji:" + found.text;
            row.title = Match.tidyName(found.name);
            row.emoji = found.text;
            row.points = Match.points(found.name, text) * 0.3;
            row.run = copy(found.text);
            row.more = [];
            return row;
        }
        return null;
    }

    function action(title, icon, run) {
        return { key: "more:" + title, title: title, detail: "", icon: icon, run: run, more: [] };
    }

    // ---- New workspaces. niri always keeps an empty one at the end.
    function lastWorkspace() {
        const here = Daemon.workspaces.filter(w => w.output === Shell.focusedScreen());
        return Math.max(1, ...here.map(w => w.idx));
    }
    function onNewWorkspace(run) {
        Daemon.ask("niri", { action: "FocusWorkspace", args: { reference: { Index: lastWorkspace() } } }, () => run());
    }
    function moveToNewWorkspace(id) {
        Daemon.niriDo("MoveWindowToWorkspace", { window_id: id, reference: { Index: lastWorkspace() }, focus: true });
        Daemon.niriDo("FocusWindow", { id: id });
    }
}
