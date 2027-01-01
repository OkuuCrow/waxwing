// The three lists of widgets on the bar, and everything you can add.

import QtQuick
import Quickshell
import qs.tokens
import qs.parts

Column {
    id: lists
    // One monitor's own lists: { left, center, right }. Without it, this
    // changes the normal ones.
    property var custom: null
    signal edited(var lists)

    readonly property var sides: ["left", "center", "right"]
    readonly property var names: ({ left: qsTr("Left"), center: qsTr("Middle"), right: qsTr("Right") })
    function widgetsOn(side) {
        return (custom ? custom[side] : Config.v["bar." + side]) ?? [];
    }

    readonly property var known: [
        { id: "menu", name: qsTr("Bird"), about: qsTr("Opens the launcher.") },
        { id: "workspaces", name: qsTr("Workspaces"), about: qsTr("One candle for each. Click to switch.") },
        { id: "strip", name: qsTr("Strip map"), about: qsTr("A tiny map of the windows on this workspace.") },
        { id: "window-title", name: qsTr("Window title"), about: qsTr("The name of the window you're in.") },
        { id: "pins", name: qsTr("Pinned apps"), about: qsTr("Your apps, and the ones that are running.") },
        { id: "clock", name: qsTr("Date and time"), about: qsTr("Opens the calendar.") },
        { id: "system", name: qsTr("System readings"), about: qsTr("CPU, GPU and RAM use and temperature.") },
        { id: "status", name: qsTr("Status"), about: qsTr("Network, sound, Bluetooth and battery. Opens quick settings.") },
        { id: "tray", name: qsTr("Tray"), about: qsTr("Icons that apps put there.") },
        { id: "privacy", name: qsTr("Privacy"), about: qsTr("Shows up while something uses the mic, camera or screen.") },
        { id: "media", name: qsTr("Music"), about: qsTr("What's playing.") },
        { id: "notifications", name: qsTr("Notifications"), about: qsTr("Opens the ones you missed.") },
        { id: "dnd", name: qsTr("Do Not Disturb"), about: qsTr("Switches it on and off.") },
        { id: "timer", name: qsTr("Timer"), about: qsTr("The candle that burns down while a timer runs.") },
        { id: "layout", name: qsTr("Keyboard layout"), about: qsTr("Which one is on, if you have more than one.") },
        { id: "clipboard", name: qsTr("Clipboard"), about: qsTr("Opens what you copied.") },
        { id: "caffeine", name: qsTr("Keep awake"), about: qsTr("Stops the screen from turning off.") },
        { id: "nightlight", name: qsTr("Night light"), about: qsTr("Switches it on and off.") },
        { id: "picker", name: qsTr("Colour picker"), about: qsTr("Copies a colour from the screen.") },
        { id: "capture", name: qsTr("Capture"), about: qsTr("Screenshots, recording, text and colours from the screen.") },
        { id: "notes", name: qsTr("Notes"), about: qsTr("A quick place to write things down.") },
        { id: "drives", name: qsTr("Drives"), about: qsTr("Shows up while a USB stick or card is plugged in.") },
        { id: "updates", name: qsTr("Updates"), about: qsTr("Shows up when there are some. Turn on looking in Extras.") },
        { id: "arrangements", name: qsTr("Saved workspaces"), about: qsTr("Opens a group of apps in the same columns.") },
        { id: "phone", name: qsTr("Phone"), about: qsTr("Your phone's battery, and sending things to it. Needs KDE Connect.") },
        { id: "screentime", name: qsTr("Screen time"), about: qsTr("How long you used each app. Off until you turn it on.") },
        { id: "todo", name: qsTr("To-do list"), about: qsTr("What's left to do.") },
        { id: "focus", name: qsTr("Focus"), about: qsTr("Burn a candle while you work.") },
        { id: "weather", name: qsTr("Weather"), about: qsTr("Shows up once the forecast is on.") },
        { id: "bars", name: qsTr("Dancing bars"), about: qsTr("They move with the music. Needs cava.") },
        { id: "battery", name: qsTr("Battery"), about: qsTr("Opens how it did today and how worn it is.") },
        { id: "game", name: qsTr("Game mode"), about: qsTr("Turns off what gets in the way of a game.") },
        { id: "keyboard", name: qsTr("On-screen keyboard"), about: qsTr("For touch screens. Needs wvkbd.") },
        { id: "space", name: qsTr("Space"), about: qsTr("An empty gap. You can add more than one.") }
    ]
    // Script widgets and plugins can go on the bar too.
    readonly property var available: {
        const scripts = (Config.v["widgets.script"] ?? []).filter(one => one.name).map(one => ({ id: "script:" + one.name, name: one.name, about: qsTr("Script widget. Runs %1").arg(one.run ?? "") }));
        const plugins = Plugins.list.filter(one => one.on && one.kind === "bar").map(one => ({ id: "plugin:" + one.id, name: one.name || one.id, about: one.about || qsTr("Plugin") }));
        return known.concat(scripts, plugins);
    }
    function about(id) {
        return available.find(one => one.id === id) ?? { id: id, name: id, about: qsTr("This one isn't there any more.") };
    }
    readonly property var unused: available.filter(one => one.id === "space" || !sides.some(side => widgetsOn(side).includes(one.id)))
    Component.onCompleted: Plugins.refresh()

    // ---- Changing them
    function copy() {
        return { left: Array.from(widgetsOn("left")), center: Array.from(widgetsOn("center")), right: Array.from(widgetsOn("right")) };
    }
    function save(all) {
        if (custom) {
            edited(all);
            return;
        }
        for (const side of sides) {
            if (JSON.stringify(all[side]) !== JSON.stringify(Array.from(widgetsOn(side))))
                Daemon.set("bar." + side, all[side]);
        }
    }
    function add(side, id) {
        const all = copy();
        all[side].push(id);
        save(all);
    }
    function remove(side, index) {
        const all = copy();
        all[side].splice(index, 1);
        save(all);
    }
    function move(side, index, by) {
        const all = copy();
        const id = all[side].splice(index, 1)[0];
        let where = index + by;
        if (where < 0 || where > all[side].length) {
            side = sides[sides.indexOf(side) + by];
            where = by > 0 ? 0 : all[side].length;
        }
        all[side].splice(where, 0, id);
        save(all);
    }

    Repeater {
        model: lists.sides
        Column {
            id: group
            required property string modelData
            readonly property var widgets: lists.widgetsOn(modelData)
            width: lists.width
            topPadding: Theme.s2
            Line {
                width: parent.width
                title: lists.names[group.modelData]
                help: group.widgets.length === 0 ? qsTr("Nothing here.") : ""
                changed: !lists.custom && Pages.changed("bar." + group.modelData)
                onReset: Daemon.ask("reset", { key: "bar." + group.modelData })
            }
            Repeater {
                id: repeater
                model: ScriptModel { values: Helpers.count(group.widgets.length) }
                ListItem {
                    id: item
                    readonly property alias buttons: moveButtons
                    required property int index
                    readonly property var widget: lists.about(group.widgets[index] ?? "")
                    x: -Theme.s2 - 2
                    width: group.width + Theme.s2 * 2 + 2
                    clickable: false
                    title: widget.name
                    detail: widget.about
                    MoveButtons {
                        id: moveButtons
                        rows: repeater
                        place: item.index
                        name: item.widget.name
                        first: group.modelData === "left" && item.index === 0
                        last: group.modelData === "right" && item.index === group.widgets.length - 1
                        onMoved: by => lists.move(group.modelData, item.index, by)
                        onRemoved: lists.remove(group.modelData, item.index)
                    }
                }
            }
        }
    }

    Section {
        width: parent.width
        title: qsTr("Add a widget")
        help: qsTr("Choose which side it goes on.")
    }
    Repeater {
        model: lists.unused
        Line {
            id: spare
            required property var modelData
            width: lists.width
            title: modelData.name
            help: modelData.about
            Row {
                Repeater {
                    model: lists.sides
                    Btn {
                        required property string modelData
                        text: lists.names[modelData]
                        flat: true
                        Accessible.name: qsTr("Add %1 to the %2").arg(spare.title).arg(text)
                        onClicked: lists.add(modelData, spare.modelData.id)
                    }
                }
            }
        }
    }
}
