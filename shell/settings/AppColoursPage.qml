// Which other apps get the same colours, and how to hook them up.

import QtQuick
import Quickshell
import Quickshell.Io
import qs.tokens
import qs.parts

Column {
    id: page
    property var apps: []
    property string open: ""           // the app whose explanation is showing
    property var answers: ({})         // what the daemon said, by app
    readonly property var on: Config.v["colour.apps"] ?? []
    onOnChanged: refresh()
    Component.onCompleted: refresh()

    function refresh() {
        Daemon.ask("apps.list", {}, answer => page.apps = answer ?? []);
    }
    function turn(id, wanted) {
        Daemon.set("colour.apps", wanted ? on.concat([id]) : on.filter(other => other !== id));
    }
    function connectApp(id) {
        Daemon.ask("apps.connect", { id: id }, (note, error) => {
            const copy = Object.assign({}, page.answers);
            copy[id] = error ? { text: error, bad: true } : { text: qsTr("Connected. %1").arg(note === "Connected." ? "" : note).trim(), bad: false };
            page.answers = copy;
            page.open = "";
            page.refresh();
        });
    }

    // The daemon's own list says which line goes in which file. People can
    // have a list of their own too.
    FileView {
        id: ours
        path: Daemon.hello.share ? Daemon.hello.share + "/data/templates/apps.json" : ""
        printErrors: false
    }
    FileView {
        id: theirs
        path: Helpers.config + "/templates/apps.json"
        printErrors: false
    }
    readonly property var recipes: read(ours.text()).concat(read(theirs.text()))
    function read(text) {
        try {
            return text ? JSON.parse(text) : [];
        } catch (problem) {
            return [];
        }
    }
    function stepsFor(id) {
        return recipes.find(app => app.id === id)?.connect ?? [];
    }

    Label {
        width: parent.width
        text: qsTr("Waxwing writes a colour file for each app that's switched on. Some apps also need one line in their own settings that points to it. That only happens when you press Connect.")
        soft: true
        wrapMode: Text.WordWrap
        bottomPadding: Theme.s2
    }
    Line {
        width: parent.width
        title: qsTr("Window borders")
        help: qsTr("The line niri draws around windows.")
        Toggle {
            label: qsTr("Window borders")
            on: page.on.includes("niri")
            onToggled: on => page.turn("niri", on)
        }
    }
    Repeater {
        model: page.apps.length
        Column {
            id: slot
            required property int index
            readonly property var app: page.apps[index] ?? {}
            readonly property var answer: page.answers[app.id] ?? null
            width: page.width
            Line {
                width: parent.width
                title: slot.app.name ?? ""
                help: slot.answer && !slot.answer.bad ? slot.answer.text : slot.app.note ?? ""
                problem: slot.answer?.bad ? slot.answer.text : ""
                Row {
                    spacing: Theme.s3
                    Label {
                        visible: slot.app.connected ?? false
                        text: qsTr("Connected")
                        soft: true
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Btn {
                        visible: (slot.app.can_connect ?? false) && !slot.app.connected && page.open !== slot.app.id
                        text: qsTr("Connect...")
                        Accessible.name: qsTr("Connect %1").arg(slot.app.name)
                        onClicked: page.open = slot.app.id
                    }
                    Toggle {
                        anchors.verticalCenter: parent.verticalCenter
                        label: slot.app.name ?? ""
                        on: page.on.includes(slot.app.id)
                        onToggled: on => page.turn(slot.app.id, on)
                    }
                }
            }
            Loader {
                active: page.open === slot.app.id
                visible: active
                width: parent.width
                sourceComponent: ConnectNote {
                    steps: page.stepsFor(slot.app.id)
                    onAccepted: page.connectApp(slot.app.id)
                    onCancelled: page.open = ""
                }
            }
        }
    }
}
