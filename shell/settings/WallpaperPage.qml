// The picture behind everything.

import QtQuick
import Quickshell
import qs.tokens
import qs.parts

Column {
    id: page
    readonly property var monitors: Config.v["wallpaper.monitors"] ?? {}
    // Every monitor that's plugged in, and ones that only have a picture saved.
    readonly property var names: Array.from(new Set(Object.keys(Daemon.outputs).concat(Object.keys(monitors)))).sort()
    property string problem: ""

    function setFor(monitor, path) {
        Daemon.ask("wallpaper.set", { monitor: monitor, path: path }, (answer, error) => page.problem = error ?? "");
    }
    function clearFor(monitor) {
        const copy = Object.assign({}, monitors);
        delete copy[monitor];
        page.problem = "";
        Daemon.set("wallpaper.monitors", copy);
    }

    Flow {
        id: top
        // With big text or a small window the words go under the picture.
        readonly property bool narrow: width < 480 * Theme.scale
        width: parent.width
        spacing: Theme.s4
        bottomPadding: Theme.s2
        Picture {
            id: picture
            path: Daemon.wallpaper.path ?? ""
            width: Math.round(Math.min(280, page.width * 0.45))
            height: Math.round(width * 0.6)
        }
        Column {
            width: top.narrow ? parent.width : parent.width - picture.width - Theme.s4
            spacing: Theme.s2
            Label { width: parent.width; text: Daemon.wallpaper.name || qsTr("No picture"); wrapMode: Text.WordWrap }
            Label {
                width: parent.width
                text: Helpers.short(Daemon.wallpaper.path ?? "")
                soft: true
                small: true
                wrapMode: Text.WrapAnywhere
                maximumLineCount: 3
            }
            Flow {
                width: parent.width
                spacing: Theme.s2
                Btn {
                    text: qsTr("Choose a wallpaper")
                    icon: "image"
                    onClicked: Daemon.ask("shell", { action: "panel", args: ["open", "wallpaper"] }, (answer, error) => page.problem = error ?? "")
                }
                Btn {
                    text: qsTr("Next one")
                    flat: true
                    onClicked: Daemon.ask("wallpaper.next", {}, (answer, error) => page.problem = error ?? "")
                }
                Btn {
                    visible: Pages.changed("wallpaper.path")
                    text: qsTr("Reset")
                    flat: true
                    onClicked: Daemon.ask("reset", { key: "wallpaper.path" })
                }
            }
        }
    }
    Label {
        visible: text !== ""
        width: parent.width
        text: page.problem
        color: Theme.hot
        wrapMode: Text.WordWrap
    }
    SettingLines {
        width: parent.width
        page: "Wallpaper"
        without: ["wallpaper.transition"]
    }
    PictureChoice {
        visible: Config.v["wallpaper.program"] !== "other"
        width: parent.width
        setting: "wallpaper.transition"
        picture: ChangePreview {}
    }

    // ---- A different picture on one monitor
    Section {
        visible: page.names.length > 1 || Object.keys(page.monitors).length > 0
        width: parent.width
        title: qsTr("Per monitor")
        help: qsTr("Leave a box empty to use the same picture as everywhere else.")
    }
    Repeater {
        model: page.names.length > 1 || Object.keys(page.monitors).length > 0 ? page.names : []
        Line {
            id: line
            required property string modelData
            readonly property string picture: page.monitors[modelData] ?? ""
            width: page.width
            wide: true
            title: Screens.title(modelData)
            help: Daemon.outputs[modelData] ? "" : qsTr("Not plugged in")
            changed: picture !== ""
            onReset: page.clearFor(modelData)
            Row {
                spacing: Theme.s2
                Picture {
                    visible: line.picture !== ""
                    path: line.picture
                    width: Math.round(Theme.control * 1.6)
                    height: Theme.control
                }
                TextControl {
                    width: Math.min(line.width - Theme.control * 1.6 - Theme.s2, Math.round(420 * Theme.scale))
                    info: ({ label: line.title, hint: qsTr("Path of a picture") })
                    value: Helpers.short(line.picture)
                    onPicked: path => path.trim() === "" ? page.clearFor(line.modelData) : page.setFor(line.modelData, path.trim())
                }
            }
        }
    }
}
