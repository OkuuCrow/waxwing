// Your own shortcuts, and a list of every shortcut there is.

import QtQuick
import Quickshell
import Quickshell.Io
import qs.tokens
import qs.parts
import "Binds.js" as Binds
import "KeyNames.js" as KeyNames

Column {
    id: page

    FileView {
        id: ours
        path: Daemon.hello.share ? Daemon.hello.share + "/data/binds.kdl" : ""
        printErrors: false
    }
    FileView {
        id: users
        path: Helpers.config + "/niri/user.kdl"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
    }
    readonly property bool newest: Daemon.hello.niri[0] > 26 || (Daemon.hello.niri[0] === 26 && Daemon.hello.niri[1] >= 12)
    readonly property var builtIn: Binds.read(ours.text(), newest).filter(bind => !bind.tapSuper || Config.v["windows.tap_super"])
    readonly property var fromFile: Binds.read(users.text(), true).map(bind => Object.assign(bind, { group: qsTr("From your user.kdl") }))
    readonly property var all: fromFile.concat(builtIn)

    readonly property var shown: {
        const words = box.text.toLowerCase().split(/\s+/).filter(word => word !== "");
        return all.filter(bind => {
            const text = (bind.title + " " + bind.keys + " " + KeyNames.nice(bind.keys) + " " + bind.group).toLowerCase();
            return words.every(word => text.includes(word));
        });
    }

    // Says if a key combination already does something.
    function warning(keys) {
        if (!keys)
            return "";
        const wanted = KeyNames.same(keys);
        const mine = (Config.v["windows.shortcuts"] ?? []).findIndex(one => KeyNames.same(one.keys ?? "") === wanted);
        if (mine >= 0 && mine !== own.editing)
            return qsTr("One of your own shortcuts already uses these keys.");
        const file = fromFile.find(bind => KeyNames.same(bind.keys) === wanted);
        if (file)
            return qsTr("Your user.kdl already uses these keys for \"%1\", and that file wins.").arg(file.title);
        const other = builtIn.find(bind => KeyNames.same(bind.keys) === wanted);
        if (other)
            return qsTr("These keys are already taken by \"%1\". If you save, yours replaces it.").arg(other.title);
        return "";
    }

    Section {
        width: parent.width
        title: qsTr("Your own")
        setting: "windows.shortcuts"
        topPadding: 0
    }
    RecordList {
        id: own
        width: parent.width
        setting: "windows.shortcuts"
        addText: qsTr("Add a shortcut")
        emptyText: qsTr("None yet. A shortcut can run any command.")
        titleOf: one => one.name || one.run || ""
        detailOf: one => KeyNames.nice(one.keys ?? "") + (one.name ? "   " + one.run : "")
        fields: [
            { key: "keys", label: qsTr("Keys"), type: "keys" },
            { key: "run", label: qsTr("Command"), type: "text", mono: true, hint: qsTr("Like firefox --new-window") },
            { key: "name", label: qsTr("Name"), type: "text", hint: qsTr("Shown in the list of shortcuts") }
        ]
        check: one => {
            if (!one.keys)
                return qsTr("Choose the keys first.");
            if (!/^([A-Za-z0-9_]+\+)*[A-Za-z0-9_]+$/.test(one.keys))
                return qsTr("Write the keys like Mod+Shift+K, with a plus between them.");
            if (!one.run)
                return qsTr("Say which command to run.");
            const wanted = KeyNames.same(one.keys);
            if (records.some((other, i) => i !== editing && KeyNames.same(other.keys ?? "") === wanted))
                return qsTr("One of your own shortcuts already uses these keys.");
            return "";
        }
        extra: Component {
            Label {
                visible: text !== ""
                text: page.warning(own.draft.keys)
                color: Theme.warn
                wrapMode: Text.WordWrap
            }
        }
    }

    Section {
        width: parent.width
        title: qsTr("Every shortcut")
        help: qsTr("Click one to give it other keys as well.")
    }
    Field {
        id: box
        width: Math.min(parent.width, Math.round(320 * Theme.scale))
        hint: qsTr("Search by name or keys")
    }
    Repeater {
        model: page.shown
        Column {
            id: slot
            required property var modelData
            required property int index
            width: page.width
            Label {
                visible: slot.index === 0 || page.shown[slot.index - 1].group !== slot.modelData.group
                text: slot.modelData.group
                soft: true
                topPadding: Theme.s3
                bottomPadding: Theme.s1
            }
            ListItem {
                x: -Theme.s2 - 2
                width: parent.width + Theme.s2 * 2 + 2
                implicitHeight: Math.round(Theme.control * 0.94)
                title: slot.modelData.title
                Accessible.description: keys.text
                onClicked: own.startNew({ run: slot.modelData.run, name: slot.modelData.title })
                Label {
                    id: keys
                    text: (slot.modelData.tap ? qsTr("Tap %1") : "%1").arg(KeyNames.nice(slot.modelData.keys))
                    soft: true
                }
            }
        }
    }
    Label {
        visible: page.shown.length === 0
        topPadding: Theme.s3
        text: qsTr("No shortcut matches that.")
        soft: true
    }
}
