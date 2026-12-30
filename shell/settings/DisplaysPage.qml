// Monitors: where they are, and how each one is set up. Nothing changes until
// you press Apply, and it goes back by itself unless you keep it.

import QtQuick
import qs.tokens
import qs.parts
import "Layout.js" as Layout

Column {
    id: page
    // What's set now, and the version you're working on.
    readonly property var now: read(Daemon.outputs)
    property var draft: []
    property string chosen: ""
    property string problem: ""
    property int secondsLeft: 0        // 0 means nothing is waiting for an answer
    readonly property bool edited: JSON.stringify(draft) !== JSON.stringify(now)
    readonly property var monitor: draft.find(one => one.name === chosen) ?? null
    readonly property var output: Daemon.outputs[chosen] ?? null

    // If monitors get plugged in or niri changed something, start again.
    onNowChanged: Qt.callLater(startAgain)
    Component.onCompleted: startAgain()
    function startAgain() {
        draft = now.map(one => Object.assign({}, one));
        if (!draft.some(one => one.name === chosen))
            chosen = draft[0]?.name ?? "";
    }

    function modeText(mode) {
        return mode.width + "x" + mode.height + "@" + (mode.refresh_rate / 1000).toFixed(3);
    }
    // Turns what niri says into the form that outputs.apply wants.
    function read(outputs) {
        return Object.keys(outputs).sort().map(name => {
            const one = outputs[name];
            const best = Math.max(0, one.modes.findIndex(mode => mode.is_preferred));
            const mode = one.modes[one.current_mode ?? best] ?? { width: 1920, height: 1080, refresh_rate: 60000 };
            return {
                name: name,
                mode: modeText(mode),
                scale: one.logical?.scale ?? 1,
                transform: Layout.turnName(one.logical?.transform),
                x: one.logical?.x ?? 0,
                y: one.logical?.y ?? 0,
                vrr: one.vrr_enabled ?? false,
                off: !one.logical
            };
        });
    }

    // Changes the chosen monitor, then closes any gaps that left.
    function change(changes) {
        problem = "";
        const list = draft.map(one => one.name === chosen ? Object.assign({}, one, changes) : one);
        const sizeChanged = ["mode", "scale", "transform", "off", "x", "y"].some(name => name in changes);
        // A moved monitor should fit the others, not the other way round.
        const moved = "x" in changes || changes.off === false;
        const anchor = moved ? list.find(one => one.name !== chosen && !one.off)?.name : chosen;
        draft = sizeChanged ? Layout.tidy(list, anchor) : list;
    }

    // ---- Apply, then keep or go back
    function apply() {
        Daemon.ask("outputs.apply", { monitors: draft }, (answer, error) => {
            problem = error ?? "";
            if (!error) {
                waiting = draft;
                secondsLeft = 15;
                Qt.callLater(() => keep.forceActiveFocus());
            }
        });
    }
    property var waiting: []
    function answer(command) {
        secondsLeft = 0;
        Daemon.ask(command, { monitors: waiting }, (answer, error) => problem = error ?? "");
    }
    Timer {
        interval: 1000
        repeat: true
        running: page.secondsLeft > 0
        onTriggered: {
            page.secondsLeft -= 1;
            if (page.secondsLeft === 0)
                page.answer("outputs.revert");
        }
    }
    // Leaving the page isn't a yes.
    Component.onDestruction: if (secondsLeft > 0) Daemon.ask("outputs.revert")

    Label {
        visible: page.draft.length === 0
        text: qsTr("niri didn't report any monitors.")
        soft: true
    }
    MonitorMap {
        visible: page.draft.length > 0
        width: parent.width
        monitors: page.draft
        chosen: page.chosen
        onPicked: name => page.chosen = name
        onMoved: (x, y) => page.change({ x: x, y: y })
        onStepped: (right, down) => {
            const me = page.monitor;
            const others = page.draft.filter(one => one.name !== me.name && !one.off).map(Layout.box);
            const place = Layout.step(Layout.box(me), others, right, down);
            if (place)
                page.change(place);
        }
    }
    // Ones that are off aren't on the map, so they need a button.
    Row {
        id: offRow
        readonly property var names: page.draft.filter(one => one.off).map(one => one.name)
        visible: names.length > 0
        spacing: Theme.s2
        Label { text: qsTr("Switched off:"); soft: true; height: Theme.control }
        Repeater {
            model: offRow.names
            Btn {
                required property string modelData
                text: modelData
                flat: modelData !== page.chosen
                onClicked: page.chosen = modelData
            }
        }
    }

    // ---- Apply, or the question after it
    Column {
        width: parent.width
        topPadding: Theme.s2
        bottomPadding: Theme.s2
        spacing: Theme.s2
        visible: page.edited || page.secondsLeft > 0 || page.problem !== ""
        Label {
            visible: page.secondsLeft > 0
            width: parent.width
            text: qsTr("Keep these settings? They go back in %1 s.").arg(page.secondsLeft)
            bold: true
            wrapMode: Text.WordWrap
        }
        Label {
            visible: page.problem !== ""
            width: parent.width
            text: page.problem
            color: Theme.hot
            wrapMode: Text.WordWrap
        }
        Row {
            spacing: Theme.s2
            Btn { id: keep; visible: page.secondsLeft > 0; text: qsTr("Keep these settings"); primary: true; onClicked: page.answer("outputs.confirm") }
            Btn { visible: page.secondsLeft > 0; text: qsTr("Go back"); onClicked: page.answer("outputs.revert") }
            Btn { visible: page.secondsLeft === 0 && page.edited; text: qsTr("Apply"); primary: true; onClicked: page.apply() }
            Btn { visible: page.secondsLeft === 0 && page.edited; text: qsTr("Undo changes"); flat: true; onClicked: page.startAgain() }
        }
    }

    MonitorSettings {
        visible: page.monitor !== null
        enabled: page.secondsLeft === 0
        opacity: enabled ? 1 : 0.45
        width: parent.width
        monitor: page.monitor
        output: page.output
        // The last one has to stay on.
        canTurnOff: page.draft.filter(one => !one.off).length > 1
        onChanged: changes => page.change(changes)
    }
}
