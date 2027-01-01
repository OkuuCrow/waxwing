// "When this happens, do that."

import QtQuick
import qs.tokens
import qs.parts

Column {
    id: page
    property var looks: []
    Component.onCompleted: Daemon.ask("look.ready", {}, answer => looks = answer ?? [])

    readonly property var whens: [
        { value: "time", label: qsTr("It's a certain time") }, { value: "app", label: qsTr("An app is open") }, { value: "monitor", label: qsTr("A monitor is plugged in") },
        { value: "wifi", label: qsTr("I'm on a Wi-Fi network") }, { value: "unplugged", label: qsTr("It runs on battery") }, { value: "low", label: qsTr("The battery is low") },
        { value: "dark", label: qsTr("Dark mode is on") }, { value: "focus", label: qsTr("A focus candle burns") }, { value: "locked", label: qsTr("The screen is locked") }
    ]
    readonly property var actions: [
        { value: "quiet", label: qsTr("Do Not Disturb") }, { value: "look", label: qsTr("Use a look") }, { value: "wallpaper", label: qsTr("Change the wallpaper") }, { value: "dark", label: qsTr("Dark mode") },
        { value: "light", label: qsTr("Light mode") }, { value: "nightlight", label: qsTr("Night light") }, { value: "game", label: qsTr("Game mode") }, { value: "open", label: qsTr("Open an app") },
        { value: "say", label: qsTr("Tell me something") }, { value: "setting", label: qsTr("Change any setting") }, { value: "run", label: qsTr("Run a command") }
    ]
    readonly property var days: [
        { value: "", label: qsTr("Every day") }, { value: "weekdays", label: qsTr("Weekdays") }, { value: "weekend", label: qsTr("Weekends") }, { value: "mon", label: qsTr("Mondays") }, { value: "tue", label: qsTr("Tuesdays") },
        { value: "wed", label: qsTr("Wednesdays") }, { value: "thu", label: qsTr("Thursdays") }, { value: "fri", label: qsTr("Fridays") }, { value: "sat", label: qsTr("Saturdays") }, { value: "sun", label: qsTr("Sundays") }
    ]
    readonly property var monitors: [{ value: "", label: qsTr("Any second one") }].concat(Object.keys(Daemon.outputs).sort().map(name => ({ value: name, label: name })))
    readonly property var undoes: ["quiet", "look", "wallpaper", "dark", "light", "nightlight", "game", "setting"]

    // Only ask for what this kind of automation needs.
    function fieldsFor(one) {
        const list = [
            { key: "name", label: qsTr("Name"), type: "text", hint: qsTr("Like School night") },
            { key: "when", label: qsTr("When"), type: "choice", options: whens }
        ];
        const when = {
            time: [{ key: "from", label: qsTr("From"), type: "text", hint: "22:00" }, { key: "to", label: qsTr("Until"), type: "text", hint: "07:00", help: qsTr("Leave empty for only that moment.") }, { key: "days", label: qsTr("On"), type: "choice", options: days }],
            app: [{ key: "app", label: qsTr("App"), type: "text", hint: qsTr("Like steam") }],
            monitor: [{ key: "monitor", label: qsTr("Monitor"), type: "choice", options: monitors }],
            wifi: [{ key: "wifi", label: qsTr("Network name"), type: "text" }],
            low: [{ key: "percent", label: qsTr("At or below"), help: qsTr("Percent."), type: "int", min: 5, max: 95, step: 5 }]
        }[one.when] ?? [];
        const act = {
            look: [{ key: "look", label: qsTr("Which look"), type: "choice", options: looks.map(look => ({ value: look.id, label: look.name })) }],
            wallpaper: [{ key: "file", label: qsTr("Picture"), type: "text", hint: "~/Pictures/night.jpg" }],
            open: [{ key: "open", label: qsTr("App"), type: "text", hint: qsTr("Like spotify") }],
            say: [{ key: "say", label: qsTr("Words"), type: "text", hint: qsTr("Go to bed") }],
            setting: [{ key: "setting", label: qsTr("Setting"), type: "text", mono: true, hint: "bar.style" }, { key: "value", label: qsTr("New value"), type: "text", mono: true, hint: "islands" }],
            run: [{ key: "run", label: qsTr("Command"), type: "text", mono: true }]
        }[one.do] ?? [];
        const end = undoes.includes(one.do) ? [{ key: "keep", label: qsTr("Leave it like that afterwards"), type: "bool", help: qsTr("Normally it's put back when it's over.") }] : [];
        return list.concat(when, [{ key: "do", label: qsTr("Do this"), type: "choice", options: actions }], act, end, [{ key: "paused", label: qsTr("Paused"), type: "bool" }]);
    }
    function describe(one) {
        const name = (list, value) => list.find(option => option.value === value)?.label ?? "";
        const when = { time: one.from + (one.to ? " - " + one.to : "") + (one.days ? ", " + name(days, one.days) : ""), app: one.app, monitor: one.monitor, wifi: one.wifi, low: one.percent + "%" }[one.when];
        const act = { look: looks.find(look => look.id === one.look)?.name, wallpaper: (one.file ?? "").split("/").pop(), open: one.open, say: one.say, setting: one.setting + " " + one.value, run: one.run }[one.do];
        return name(whens, one.when) + (when ? " (" + when + ")" : "") + "  →  " + name(actions, one.do) + (act ? ": " + act : "");
    }

    Label {
        width: parent.width
        bottomPadding: Theme.s2
        soft: true
        wrapMode: Text.WordWrap
        text: qsTr("Waxwing looks every few seconds. When something is true it does the thing, and when it's over it puts things back.")
    }
    RecordList {
        id: list
        width: parent.width
        setting: "automations"
        addText: qsTr("Add an automation")
        emptyText: qsTr("None yet. A good first one: when a focus candle burns, use the quiet look.")
        blank: ({ when: "time", do: "quiet", percent: 20 })
        fields: page.fieldsFor(draft)
        titleOf: one => one.name + (one.paused ? " (" + qsTr("paused") + ")" : Daemon.automations.includes(one.name) ? " (" + qsTr("on now") + ")" : "")
        detailOf: one => page.describe(one)
        check: one => {
            const time = /^([01]?\d|2[0-3]):[0-5]\d$/;
            if (!one.name)
                return qsTr("Give it a name.");
            if (one.when === "time" && (!time.test(one.from ?? "") || (one.to && !time.test(one.to))))
                return qsTr("Write times like 22:00.");
            if ((one.when === "app" && !one.app) || (one.when === "wifi" && !one.wifi))
                return qsTr("Say which one.");
            const needs = { look: "look", wallpaper: "file", open: "open", say: "say", setting: "setting", run: "run" }[one.do];
            if (needs && !one[needs])
                return qsTr("Fill in what it should do.");
            // Leave out parts that belong to another choice.
            const keep = page.fieldsFor(one).map(field => field.key);
            for (const key of Object.keys(one)) {
                if (!keep.includes(key))
                    delete one[key];
            }
            return "";
        }
    }
}
