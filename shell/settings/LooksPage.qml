// Ready-made looks, a button that rolls the dice, and saving or opening looks
// as files.

import QtQuick
import Quickshell
import Quickshell.Io
import qs.tokens
import qs.parts

Column {
    id: page
    property string saved: ""
    property string saveProblem: ""
    property string openProblem: ""
    property var look: null            // { name, changes, wallpaper } of the opened file
    property string lookPath: ""
    property bool applied: false
    property var files: []             // looks we found nearby

    function save() {
        let path = savePath.text.trim();
        if (path === "")
            return;
        if (!path.endsWith(".waxwing"))
            path += ".waxwing";
        savePath.text = path;
        Daemon.ask("look.save", { path: path }, (answer, error) => {
            saveProblem = error ?? "";
            saved = error ? "" : path;
            finder.running = true;
        });
    }
    function read(path) {
        path = path.trim();
        if (path === "")
            return;
        openPath.text = path;
        applied = false;
        Daemon.ask("look.read", { path: path }, (answer, error) => {
            openProblem = error ?? "";
            look = answer;
            lookPath = path;
        });
    }
    function apply() {
        Daemon.ask("look.apply", { path: lookPath }, (answer, error) => {
            openProblem = error ?? "";
            applied = !error;
        });
    }
    function undo() {
        Daemon.ask("look.undo", {}, (answer, error) => {
            openProblem = error ?? "";
            applied = false;
            if (!error)
                read(lookPath);
        });
    }
    // "bar.left" -> "Bar: Left side"
    function nameOf(key) {
        const info = Pages.info(key);
        return info ? qsTr("%1: %2").arg(Pages.page(Pages.homeOf(info)).title).arg(info.label) : key;
    }
    // Makes a value easy to read: true -> "on", "#fff" stays.
    function show(key, value) {
        const option = (Pages.info(key)?.options ?? []).find(one => one.value === value);
        if (option)
            return option.label;
        if (value === true || value === false)
            return value ? qsTr("on") : qsTr("off");
        if (value === "" || value === null || value === undefined)
            return qsTr("empty");
        // Lists have a length. (Array.isArray doesn't know these ones.)
        if (typeof value === "object" && value.length !== undefined)
            return Array.from(value).join(", ") || qsTr("nothing");
        if (typeof value === "object")
            return Object.keys(value).map(name => name + " " + value[name]).join(", ") || qsTr("nothing");
        return String(value);
    }

    Process {
        id: finder
        running: true
        command: ["find", Helpers.home + "/Documents", Helpers.home + "/Downloads", "-maxdepth", "1", "-name", "*.waxwing", "-type", "f"]
        stdout: StdioCollector {
            onStreamFinished: page.files = text.split("\n").filter(line => line !== "").sort().slice(0, 12)
        }
    }

    // ---- Looks that come with Waxwing
    property var ready: []
    property string used: ""           // the last one you clicked
    property int steps: 0              // how often you can press Undo
    Component.onCompleted: Daemon.ask("look.ready", {}, answer => ready = answer ?? [])
    function use(id) {
        Daemon.ask(id === "" ? "look.surprise" : "look.use", { id: id }, (answer, error) => {
            openProblem = error ?? "";
            if (error)
                return;
            used = id;
            steps += 1;
        });
    }
    Label {
        width: parent.width
        bottomPadding: Theme.s2
        soft: true
        wrapMode: Text.WordWrap
        text: qsTr("These change shapes and animations. Your wallpaper, colours and what's on the bar stay.")
    }
    Grid {
        id: grid
        width: parent.width
        columns: Math.max(2, Math.floor(width / (200 * Theme.scale)))
        spacing: Theme.s3
        Repeater {
            model: page.ready
            Tile {
                id: tile
                required property var modelData
                width: Math.floor((grid.width - (grid.columns - 1) * grid.spacing) / grid.columns)
                title: modelData.name
                detail: modelData.about
                chosen: page.used === modelData.id
                onClicked: page.use(modelData.id)
                MiniDesktop { anchors.fill: parent; original: true; look: tile.modelData.settings; busy: tile.busy }
            }
        }
    }
    Row {
        topPadding: Theme.s3
        spacing: Theme.s2
        Btn { primary: true; icon: "dice"; text: qsTr("Surprise me"); onClicked: page.use("") }
        Btn {
            visible: page.steps > 0
            text: qsTr("Undo")
            icon: "undo"
            onClicked: Daemon.ask("look.undo", {}, (answer, error) => {
                page.steps -= 1;
                page.used = "";
                page.openProblem = error ?? "";
            })
        }
    }

    Section {
        width: parent.width
        topPadding: Theme.s4 * 1.5
        title: qsTr("Save how it looks now")
        help: qsTr("Puts the colours, the bar, fonts, gaps and the wallpaper in one file. Your location, shortcuts and commands stay out of it, so it's fine to share.")
    }
    Row {
        width: parent.width
        spacing: Theme.s2
        topPadding: Theme.s1
        Field {
            id: savePath
            width: Math.min(parent.width - saveButton.width - Theme.s2, Math.round(420 * Theme.scale))
            text: "~/Documents/my-look.waxwing"
            label: qsTr("File to save")
            onAccepted: page.save()
        }
        Btn { id: saveButton; text: qsTr("Save look"); onClicked: page.save() }
    }
    Label {
        visible: text !== ""
        width: parent.width
        topPadding: Theme.s1
        text: page.saveProblem || (page.saved ? qsTr("Saved as %1.").arg(page.saved) : "")
        color: page.saveProblem ? Theme.hot : Theme.inkSoft
        wrapMode: Text.WordWrap
    }

    Section {
        width: parent.width
        topPadding: Theme.s4 * 1.5
        title: qsTr("Open a look")
        help: qsTr("You see what would change before anything does. A look can't run commands.")
    }
    Row {
        width: parent.width
        spacing: Theme.s2
        topPadding: Theme.s1
        Field {
            id: openPath
            width: Math.min(parent.width - openButton.width - Theme.s2, Math.round(420 * Theme.scale))
            text: "~/Documents/"
            label: qsTr("File to open")
            onAccepted: page.read(text)
        }
        Btn { id: openButton; text: qsTr("Show changes"); onClicked: page.read(openPath.text) }
    }
    Item { width: 1; height: Theme.s1 }
    Repeater {
        model: page.files
        ListItem {
            required property string modelData
            x: -Theme.s2 - 2
            width: page.width + Theme.s2 * 2 + 2
            title: modelData.split("/").pop().replace(/\.waxwing$/, "")
            detail: Helpers.short(modelData)
            marked: page.look !== null && page.lookPath === Helpers.short(modelData)
            onClicked: page.read(Helpers.short(modelData))
        }
    }
    Label {
        visible: page.openProblem !== ""
        width: parent.width
        topPadding: Theme.s2
        text: page.openProblem
        color: Theme.hot
        wrapMode: Text.WordWrap
    }

    // ---- What the opened look would change
    Column {
        visible: page.look !== null
        width: parent.width
        Section {
            width: parent.width
            title: page.look?.name ?? ""
            help: {
                if (page.applied)
                    return qsTr("In use now.");
                const count = page.look?.changes.length ?? 0;
                if (count === 0)
                    return qsTr("Only the wallpaper would change.");
                return count === 1 ? qsTr("This would change the wallpaper and 1 setting:") : qsTr("This would change the wallpaper and %1 settings:").arg(count);
            }
        }
        Repeater {
            model: page.applied ? [] : page.look?.changes ?? []
            Row {
                id: change
                required property var modelData
                width: page.width
                spacing: Theme.s3
                height: Math.max(name.implicitHeight, values.implicitHeight) + Theme.s1 * 2
                Label {
                    id: name
                    width: Math.round(parent.width * 0.4)
                    text: page.nameOf(change.modelData.key)
                    wrapMode: Text.WordWrap
                }
                Label {
                    id: values
                    width: parent.width - name.width - parent.spacing
                    text: qsTr("%1  →  %2").arg(page.show(change.modelData.key, change.modelData.from)).arg(page.show(change.modelData.key, change.modelData.to))
                    soft: true
                    wrapMode: Text.WordWrap
                }
            }
        }
        Row {
            topPadding: Theme.s2
            spacing: Theme.s2
            Btn { visible: !page.applied; text: qsTr("Use this look"); primary: true; onClicked: page.apply() }
            Btn { visible: page.applied; text: qsTr("Undo"); onClicked: page.undo() }
        }
    }
}
