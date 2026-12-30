pragma Singleton

// Gets notifications from apps, remembers them, and decides which ones pop up.
//
// Every notification becomes an "entry":
// { key, kind, nid, app, appId, icon, image, title, body, time, critical, seen }
// "live" has the real notification for as long as the app still knows it, so
// its buttons work. It isn't saved.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import qs.parts

Singleton {
    id: store

    property var history: []        // newest first
    property var popups: []         // newest first
    property int missed: 0          // how many came during Do Not Disturb
    property var live: ({})         // the real notifications, by key
    property int count: 0           // for making keys

    readonly property int keep: Config.v["notifications.keep"] ?? 100
    readonly property int mostPopups: 4
    // Looking at the list counts as seeing them.
    readonly property int unseen: panelOpen ? 0 : history.filter(one => !one.seen).length

    function now() {
        return Math.floor(Date.now() / 1000);
    }
    function newKey() {
        count += 1;
        return Date.now() + "-" + count;
    }

    // ---- Notifications from apps
    NotificationServer {
        id: server
        bodySupported: true
        actionsSupported: true
        imageSupported: true
        inlineReplySupported: true
        persistenceSupported: true
        keepOnReload: true
        onNotification: notification => store.receive(notification)
    }

    // An app can change a notification later, like a download that finishes.
    Instantiator {
        model: server.trackedNotifications
        delegate: Connections {
            required property var modelData
            target: modelData
            function onSummaryChanged() { Qt.callLater(store.update, modelData); }
            function onBodyChanged() { Qt.callLater(store.update, modelData); }
            function onClosed() { store.closed(modelData); }
        }
    }

    function receive(notification) {
        if (notification.lastGeneration) {
            // The shell reloaded. This one is in the history already.
            const old = history.find(one => one.nid === notification.id);
            if (old) {
                notification.tracked = true;
                live[old.key] = notification;
                live = Object.assign({}, live);
                return;
            }
        }
        // niri says so too when it saves a screenshot. Ours has a preview.
        if (notification.appName === "niri" && notification.summary === "Screenshot captured" && notification.image)
            return;
        const entry = read(notification, newKey());
        if (listed("notifications.never", entry))
            return;
        notification.tracked = true;
        const all = Object.assign({}, live);
        all[entry.key] = notification;
        live = all;
        if (!notification.transient)
            remember(entry);
        if (!listed("notifications.quiet", entry))
            offer(entry);
    }

    // Makes an entry out of what the app sent.
    function read(notification, key) {
        return {
            key: key,
            kind: "app",
            nid: notification.id,
            app: notification.appName || Apps.name(notification.desktopEntry),
            appId: notification.desktopEntry || notification.appName,
            icon: iconFor(notification),
            image: notification.image ?? "",
            title: plain(notification.summary),
            body: plain(notification.body),
            time: now(),
            critical: notification.urgency === NotificationUrgency.Critical,
            seen: false
        };
    }

    function iconFor(notification) {
        const name = (notification.appIcon ?? "").replace(/^file:\/\//, "");
        if (name.startsWith("/") || (name && Quickshell.hasThemeIcon(name)))
            return Apps.picture(name);
        const entry = Apps.entry(notification.desktopEntry || notification.appName);
        return entry ? Apps.picture(entry.icon || entry.id) : "";
    }

    // Some apps send bold text and links even though we say we can't show
    // them. This leaves only the words.
    function plain(text) {
        return (text ?? "")
            .replace(/<br\s*\/?>/gi, "\n")
            .replace(/<\/?(a|b|i|u|s|p|img|span|font|em|strong|small|big|tt|sub|sup|code|pre|div|html|body|ul|li|qt)\b[^>]*>/gi, "")
            .replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"").replace(/&(#39|apos);/g, "'").replace(/&nbsp;/g, " ").replace(/&amp;/g, "&")
            .trim();
    }

    function keyOf(notification) {
        return Object.keys(live).find(key => live[key] === notification) ?? "";
    }

    function update(notification) {
        const key = notification ? keyOf(notification) : "";
        if (key === "")
            return;
        const entry = read(notification, key);
        if (history.some(one => one.key === key))
            history = [entry].concat(history.filter(one => one.key !== key));
        save.restart();
        if (popups.some(one => one.key === key))
            popups = popups.map(one => one.key === key ? entry : one);
        else if (!listed("notifications.quiet", entry))
            offer(entry);
    }

    // The app took it back, or we closed it.
    function closed(notification) {
        const key = keyOf(notification);
        if (key === "")
            return;
        const all = Object.assign({}, live);
        delete all[key];
        live = all;
        popups = popups.filter(one => one.key !== key);
        // Pictures sent as data are gone once the app's notification is.
        change(key, one => ({ image: one.image.startsWith("image://qsimage") ? "" : one.image }));
    }

    // ---- Rules for each app
    function listed(setting, entry) {
        return (Config.v[setting] ?? []).some(name => Apps.same(name, entry.appId) || Apps.same(name, entry.app));
    }
    function setListed(setting, entry, on) {
        const list = (Config.v[setting] ?? []).filter(name => !Apps.same(name, entry.appId) && !Apps.same(name, entry.app));
        Daemon.set(setting, on ? list.concat([entry.appId || entry.app]) : list);
    }

    // ---- Popups
    // Shows it, unless Do Not Disturb is on.
    function offer(entry, always) {
        if (Shell.dnd && !entry.critical && !always) {
            missed += 1;
            return;
        }
        // No popup for something you're already looking at.
        if (panelOpen && entry.kind === "app" && !entry.critical)
            return;
        let list = [entry].concat(popups);
        // Too many: the oldest one goes, but critical ones wait their turn.
        while (list.length > mostPopups) {
            const oldest = list.map(one => one.critical).lastIndexOf(false);
            if (oldest <= 0)
                break;
            list = list.filter((one, i) => i !== oldest);
        }
        popups = list;
    }

    // Takes a popup off the screen. It stays in the history.
    function hide(key) {
        popups = popups.filter(one => one.key !== key);
        const real = live[key];
        // Nobody can find these again, so tell the app it's over.
        if (real && !history.some(one => one.key === key))
            real.expire();
    }
    // The same, but because you closed it.
    function dismiss(key) {
        change(key, () => ({ seen: true }));
        popups = popups.filter(one => one.key !== key);
        live[key]?.dismiss();
    }

    // A small message from Waxwing itself.
    function notice(title, body, extra) {
        const entry = Object.assign({
            key: newKey(), kind: "notice", nid: 0, app: "Waxwing", appId: "waxwing", icon: "", image: "",
            title: title, body: body ?? "", time: now(), critical: false, seen: false, symbol: "info", buttons: []
        }, extra ?? {});
        // The same message again takes the place of the old one.
        popups = popups.filter(one => one.kind !== "notice" || one.title !== title || one.body !== entry.body);
        offer(entry, entry.always ?? true);
        return entry;
    }

    // The panel shows them all, so popups aren't needed any more. Critical
    // ones come back when it closes if you didn't clear them.
    readonly property bool panelOpen: Shell.panel === "notifications"
    onPanelOpenChanged: if (panelOpen) popups = popups.filter(one => one.critical || one.stays)

    // ---- After Do Not Disturb
    readonly property bool dnd: Shell.dnd
    onDndChanged: {
        if (!dnd && missed > 0)
            notice(qsTr("%1 while you were away.").arg(missed), "", { kind: "missed", symbol: "bell" });
        missed = 0;
    }

    // ---- Things the daemon tells us about
    Connections {
        target: Daemon
        function onHappened(name, data) {
            if (name === "reminder")
                store.remind(data);
            else if (name === "timer_done")
                store.timerDone(data);
            else if (name === "error")
                store.notice(data?.text ?? "", "", { symbol: "warning" });
            else if (name === "outputs_reverted")
                store.notice(qsTr("The screens are back to how they were."), qsTr("Nobody said to keep the change."), { symbol: "monitor" });
        }
    }

    function remind(event) {
        const start = new Date(event.start);
        const minutes = Math.round((start.getTime() - Date.now()) / 60000);
        let when = Format.time(start);
        if (minutes > 0)
            when += ", " + qsTr("in %1").arg(Format.length(minutes * 60));
        else if (minutes === 0)
            when += ", " + qsTr("now");
        const entry = notice(event.title, event.place ? when + "\n" + event.place : when, {
            kind: "reminder", symbol: "calendar", app: qsTr("Calendar"), appId: "waxwing-calendar", stays: true, always: false,
            buttons: [{ text: qsTr("Snooze 5 min"), run: () => store.snooze(event) }]
        });
        remember({ key: entry.key, kind: "reminder", nid: 0, app: entry.app, appId: entry.appId, icon: "", image: "", symbol: "calendar", title: entry.title, body: entry.body, time: entry.time, critical: false, seen: false });
    }

    property var snoozed: []        // [{ event, at }]
    function snooze(event) {
        snoozed = snoozed.concat([{ event: event, at: now() + 5 * 60 }]);
    }
    Timer {
        interval: 5000
        repeat: true
        running: store.snoozed.length > 0
        onTriggered: {
            const due = store.snoozed.filter(one => one.at <= store.now());
            store.snoozed = store.snoozed.filter(one => one.at > store.now());
            due.forEach(one => store.remind(one.event));
        }
    }

    function timerDone(timer) {
        const focus = timer.kind === "focus";
        const start = (kind, seconds, label) => () => Daemon.ask("timer.start", { kind: kind, seconds: seconds, label: label });
        const buttons = [{ text: qsTr("Start again"), run: start(timer.kind, timer.length, timer.label ?? "") }];
        if (focus)
            buttons.unshift({ text: qsTr("Take 5 min off"), run: start("timer", 5 * 60, qsTr("Break")) });
        notice(timer.label || (focus ? qsTr("Focus time is over.") : qsTr("Time's up.")), timer.length >= 60 ? qsTr("That was %1.").arg(Format.length(timer.length)) : "", {
            kind: "timer", symbol: "timer", stays: true, buttons: buttons
        });
    }

    // ---- History
    function remember(entry) {
        history = [entry].concat(history).slice(0, keep);
        save.restart();
    }
    // Changes some parts of one entry.
    function change(key, parts) {
        if (!history.some(one => one.key === key))
            return;
        history = history.map(one => one.key === key ? Object.assign({}, one, parts(one)) : one);
        save.restart();
    }
    function forget(keys) {
        history = history.filter(one => !keys.includes(one.key));
        popups = popups.filter(one => !keys.includes(one.key));
        for (const key of keys)
            live[key]?.dismiss();
        save.restart();
    }
    function forgetAll() {
        forget(history.map(one => one.key));
    }
    function markSeen() {
        if (history.every(one => one.seen))
            return;
        history = history.map(one => one.seen ? one : Object.assign({}, one, { seen: true }));
        save.restart();
    }

    // Does what clicking the notification should do.
    function activate(key) {
        const real = live[key];
        const main = real?.actions.find(action => action.identifier === "default");
        if (main) {
            change(key, () => ({ seen: true }));
            main.invoke();
            return true;
        }
        return false;
    }

    // ---- The file it's all saved in
    readonly property string folder: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/waxwing"
    FileView {
        id: file
        path: store.folder + "/notifications.json"
        blockLoading: true
        printErrors: false
        onLoaded: {
            try {
                store.history = (JSON.parse(text()).history ?? []).slice(0, store.keep);
            } catch (problem) {
                console.warn("The notification history can't be read, so it starts empty.");
            }
        }
        onSaved: lockDown.running = true
    }
    // Only you should be able to read these.
    Process {
        id: lockDown
        command: ["chmod", "600", store.folder + "/notifications.json"]
    }
    Timer {
        id: save
        interval: 800
        onTriggered: file.setText(JSON.stringify({
            history: store.history.map(one => Object.assign({}, one, { image: one.image.startsWith("image://qsimage") ? "" : one.image }))
        }))
    }
}
