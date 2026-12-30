// Choose a wallpaper and how its colours are used.

import QtQuick
import Quickshell
import qs.tokens
import qs.parts

Panel {
    id: panel
    name: "wallpaper"
    panelWidth: Math.min(Math.round(760 * Theme.scale), width - Theme.s4 * 2)

    property var all: []
    property bool looked: false         // true once the list has come
    property string monitor: ""         // "" means every monitor
    readonly property var screens: Quickshell.screens.map(s => s.name)
    readonly property var special: Config.v["wallpaper.monitors"] ?? {}
    // The one on the chosen monitor right now.
    readonly property string now: (monitor !== "" && special[monitor]) || Daemon.wallpaper.path || ""
    readonly property var found: {
        const typed = search.text.trim().toLowerCase();
        return typed === "" ? all : all.filter(one => (one.name + " " + (one.by ?? "")).toLowerCase().includes(typed));
    }

    onOpened: {
        search.text = "";
        monitor = "";
        load();
        search.focusNow();
    }
    function load() {
        Daemon.ask("wallpaper.list", {}, answer => {
            panel.all = answer ?? [];
            panel.looked = true;
            Qt.callLater(() => grid.positionViewAtIndex(Math.max(0, panel.found.findIndex(one => one.path === panel.now)), GridView.Contain));
        });
    }
    Connections {
        target: Daemon
        function onConfigInfoChanged() {
            if (panel.wanted && (Daemon.configInfo.changed ?? []).includes("wallpaper.folders"))
                panel.load();
        }
    }

    function choose(path) {
        if (monitor !== "") {
            Daemon.ask("wallpaper.set", { path: path, monitor: monitor });
            return;
        }
        // "Every monitor" really means all of them.
        if (Object.keys(special).length > 0)
            Daemon.set("wallpaper.monitors", {});
        // In light mode you can have a picture of its own.
        if (!Theme.dark && Config.v["wallpaper.light_path"])
            Daemon.set("wallpaper.light_path", path);
        else
            Daemon.ask("wallpaper.set", { path: path });
    }

    Column {
        id: column
        width: parent.width
        spacing: Theme.s3

        // ---- Top line
        Item {
            width: parent.width
            height: Theme.control
            Label {
                x: Theme.s1
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("Wallpaper")
                heading: true
            }
            Row {
                anchors.right: parent.right
                spacing: Theme.s1
                Field {
                    id: search
                    width: Math.round(200 * Theme.scale)
                    hint: qsTr("Search")
                    onAccepted: if (panel.found.length > 0) panel.choose(panel.found[Math.max(0, grid.currentIndex)].path)
                    Keys.onDownPressed: grid.take()
                }
                IconButton {
                    icon: "folder"
                    label: qsTr("Folders to look in")
                    onClicked: {
                        Shell.panel = "";
                        Quickshell.execDetached(["waxwing", "settings", "Wallpaper"]);
                    }
                }
                Btn {
                    text: qsTr("Next")
                    icon: "next"
                    flat: true
                    onClicked: Daemon.ask("wallpaper.next")
                }
            }
        }
        Choice {
            visible: panel.screens.length > 1
            label: qsTr("Monitor")
            options: [{ value: "", label: qsTr("Every monitor") }].concat(panel.screens.map(name => ({ value: name, label: name })))
            current: panel.monitor
            onPicked: value => panel.monitor = value
        }

        // ---- The pictures
        GridView {
            id: grid
            readonly property int columns: Math.max(2, Math.floor(width / Math.round(170 * Theme.scale)))
            readonly property int words: Theme.textBody + Theme.textSmall + Theme.s3
            // Each picture has a gap on its right, so the last one needs a bit extra.
            width: parent.width + Theme.s2
            height: Math.min(contentHeight, Math.max(cellHeight, Math.min(cellHeight * 3, panel.room - controls.height - Theme.control * 4)))
            visible: panel.found.length > 0
            cellWidth: Math.floor(width / columns)
            cellHeight: Math.round((cellWidth - Theme.s2) * 0.6) + words + Theme.s2
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            cacheBuffer: 0
            model: panel.found
            activeFocusOnTab: true
            keyNavigationEnabled: true
            currentIndex: -1
            Keys.onReturnPressed: if (currentIndex >= 0) panel.choose(panel.found[currentIndex].path)
            Keys.onUpPressed: event => {
                // Up from the first row goes back to the search box.
                if (currentIndex < columns)
                    search.focusNow();
                else
                    event.accepted = false;
            }
            function take() {
                forceActiveFocus(Qt.TabFocusReason);
                if (currentIndex < 0)
                    currentIndex = 0;
            }
            onActiveFocusChanged: if (activeFocus && currentIndex < 0) currentIndex = Math.max(0, panel.found.findIndex(one => one.path === panel.now))
            delegate: WallpaperTile {
                required property var modelData
                required property int index
                width: grid.cellWidth
                height: grid.cellHeight
                picture: modelData
                current: modelData.path === panel.now
                selected: grid.activeFocus && index === grid.currentIndex
                onClicked: panel.choose(modelData.path)
            }
        }
        Empty {
            visible: panel.looked && panel.found.length === 0
            width: parent.width
            text: panel.all.length > 0 ? qsTr("Nothing like that.") : qsTr("No pictures in those folders.")
        }

        // ---- Colours
        Column {
            id: controls
            width: parent.width
            spacing: Theme.s2
            Hairline { width: parent.width }
            Item {
                width: parent.width
                height: Theme.control
                Row {
                    x: Theme.s1
                    height: parent.height
                    spacing: Theme.s2
                    Label { anchors.verticalCenter: parent.verticalCenter; text: qsTr("Colour"); rightPadding: Theme.s1 }
                    Repeater {
                        model: Daemon.palette.swatches ?? []
                        Swatch {
                            required property var modelData
                            required property int index
                            anchors.verticalCenter: parent.verticalCenter
                            color: modelData
                            number: index + 1
                            chosen: fromPicture && (Config.v["colour.swatch"] ?? 0) === index
                            readonly property bool fromPicture: (Config.v["colour.source"] ?? "wallpaper") === "wallpaper"
                            onClicked: {
                                if (!fromPicture)
                                    Daemon.set("colour.source", "wallpaper");
                                Daemon.set("colour.swatch", index);
                            }
                        }
                    }
                }
                Row {
                    anchors.right: parent.right
                    height: parent.height
                    Choice {
                        anchors.verticalCenter: parent.verticalCenter
                        label: qsTr("Light or dark")
                        options: [{ value: "light", label: qsTr("Light") }, { value: "dark", label: qsTr("Dark") }, { value: "sunset", label: qsTr("Follow the sun") }]
                        current: Config.v["colour.mode"] ?? "dark"
                        onPicked: value => Daemon.set("colour.mode", value)
                    }
                }
            }
            Item {
                width: parent.width
                height: Theme.control
                Row {
                    x: Theme.s1
                    height: parent.height
                    spacing: Theme.s2
                    Label { anchors.verticalCenter: parent.verticalCenter; text: qsTr("Strength"); rightPadding: Theme.s1 }
                    Slider {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.round(170 * Theme.scale)
                        label: qsTr("Strength of the colours")
                        step: 0.05
                        value: Config.v["colour.strength"] ?? 0.6
                        onReleased: value => Daemon.set("colour.strength", Math.round(value * 100) / 100)
                    }
                }
                Row {
                    anchors { right: parent.right; rightMargin: Theme.s2 }
                    height: parent.height
                    spacing: Theme.s2
                    Label { anchors.verticalCenter: parent.verticalCenter; text: qsTr("Keep these colours") }
                    Toggle {
                        anchors.verticalCenter: parent.verticalCenter
                        label: qsTr("Keep these colours")
                        on: Config.v["colour.pinned"] ?? false
                        onToggled: on => Daemon.set("colour.pinned", on)
                    }
                    Item { width: Theme.s3; height: 1 }
                    Label { anchors.verticalCenter: parent.verticalCenter; text: qsTr("Change every %1").arg(Format.length((Config.v["wallpaper.slideshow_minutes"] ?? 30) * 60)) }
                    Toggle {
                        anchors.verticalCenter: parent.verticalCenter
                        label: qsTr("Slideshow")
                        on: Config.v["wallpaper.slideshow"] ?? false
                        onToggled: on => Daemon.set("wallpaper.slideshow", on)
                    }
                }
            }
        }
    }
}
