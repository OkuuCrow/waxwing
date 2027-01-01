// Things you copied before. Enter copies one again.

import QtQuick
import Quickshell
import qs.tokens
import qs.parts
import "Match.js" as Match

Column {
    id: root
    property string text: ""
    property int current: 0
    signal done

    readonly property var all: Daemon.clipboard ?? []
    readonly property var found: {
        const typed = text.trim();
        const words = {
            link: qsTr("link"), colour: qsTr("colour"), file: qsTr("file"), image: qsTr("picture")
        };
        const list = typed === "" ? all : all.filter(one => Match.plain(one.text).includes(Match.plain(typed)) || (words[one.what ?? one.kind] ?? "").startsWith(typed.toLowerCase()));
        // Pinned ones stay at the top.
        return list.filter(one => one.pinned).concat(list.filter(one => !one.pinned));
    }
    readonly property var chosen: found[current] ?? null
    onTextChanged: {
        chosenId = "";
        current = 0;
    }
    // Pinning moves things around. Stay on the same one if it's still there.
    property string chosenId: ""
    onFoundChanged: {
        const place = found.findIndex(one => one.id === chosenId);
        current = place >= 0 ? place : Math.max(0, Math.min(current, found.length - 1));
        // The list needs a moment to move its rows first.
        if (place >= 0)
            Qt.callLater(() => list.positionViewAtIndex(root.current, ListView.Contain));
    }

    function copy(one) {
        if (!one)
            return;
        Daemon.ask("clipboard.copy", { id: one.id });
        done();
    }
    function pin(one) {
        if (!one)
            return;
        chosenId = one.id;
        Daemon.ask("clipboard.pin", { id: one.id, pinned: !one.pinned });
    }
    function forget(one) {
        if (one)
            Daemon.ask("clipboard.delete", { id: one.id });
    }
    function open(one) {
        done();
        const first = one.text.split("\n")[0].trim();
        Daemon.ask("open", { path: first.startsWith("file://") ? decodeURIComponent(first.slice(7)) : first });
    }
    function move(steps) {
        chosenId = "";
        current = Math.max(0, Math.min(found.length - 1, current + steps));
        list.positionViewAtIndex(current, ListView.Contain);
    }

    // The launcher sends keys here first. Answers true if it used the key.
    function press(event, box) {
        switch (event.key) {
        case Qt.Key_Down: move(1); return true;
        case Qt.Key_Up: move(-1); return true;
        case Qt.Key_PageDown: move(6); return true;
        case Qt.Key_PageUp: move(-6); return true;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            copy(chosen);
            return true;
        case Qt.Key_P:
            if (!(event.modifiers & Qt.ControlModifier))
                return false;
            pin(chosen);
            return true;
        case Qt.Key_Delete:
            // In the middle of what you typed, Delete is for the text.
            if (box.cursorPosition < box.length)
                return false;
            forget(chosen);
            return true;
        }
        return false;
    }

    spacing: Theme.s1

    ListView {
        id: list
        width: parent.width
        height: Math.min(contentHeight, (Theme.control + Theme.s2) * 10)
        visible: root.found.length > 0
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: ScriptModel { values: root.found.map(one => one.id) }
        delegate: ClipboardRow {
            required property string modelData
            required property int index
            width: list.width
            entry: root.found.find(one => one.id === modelData) ?? ({})
            selected: index === root.current
            onClicked: root.copy(entry)
            onPin: root.pin(entry)
            onForget: root.forget(entry)
            onOpen: root.open(entry)
            onReadCode: {
                Daemon.ask("capture.code", { path: entry.path }, Shell.sayCopied);
                root.done();
            }
        }
    }
    Empty {
        visible: root.found.length === 0
        width: parent.width
        text: {
            if (root.all.length > 0)
                return qsTr("Nothing like that.");
            if (Config.v["clipboard.on"] === false)
                return qsTr("Clipboard history is off. Turn it on in Settings.");
            return qsTr("Copy something and it shows up here.");
        }
    }

    Item { width: 1; height: Theme.s1 }
    Item {
        width: parent.width
        height: Theme.control
        Row {
            x: Theme.s2
            height: parent.height
            spacing: Theme.s2
            Toggle {
                anchors.verticalCenter: parent.verticalCenter
                on: Daemon.clipboardPrivate
                label: qsTr("Private mode")
                onToggled: on => Daemon.ask("clipboard.private", { on: on })
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: Daemon.clipboardPrivate ? qsTr("Private. Nothing you copy is kept.") : qsTr("Private mode")
                soft: !Daemon.clipboardPrivate
            }
        }
        // Asks once more, because it can't be undone.
        Btn {
            id: clear
            property bool sure: false
            readonly property int count: root.all.filter(one => !one.pinned).length
            anchors.right: parent.right
            visible: count > 0
            flat: true
            danger: sure
            text: sure ? qsTr("Delete %1 for good").arg(count) : qsTr("Forget everything")
            onClicked: {
                if (sure)
                    Daemon.ask("clipboard.clear");
                sure = !sure;
            }
            Timer {
                interval: 4000
                running: clear.sure
                onTriggered: clear.sure = false
            }
        }
    }
}
