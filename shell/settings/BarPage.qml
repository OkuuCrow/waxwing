// The bar: its settings, what's on it, and changes for single monitors.

import QtQuick
import qs.tokens
import qs.parts

Column {
    id: page
    property string problem: ""
    readonly property var monitors: Config.v["bar.monitor"] ?? {}
    // With one monitor there's nothing to be different from.
    readonly property var names: {
        const all = Array.from(new Set(Object.keys(Daemon.outputs).concat(Object.keys(monitors)))).sort();
        return all.length > 1 ? all : [];
    }

    PictureChoice {
        width: parent.width
        setting: "bar.style"
        across: 4
        shape: 0.42
        picture: MiniDesktop {
            property string value: ""
            property bool busy: false
            look: ({ "bar.style": value })
        }
    }
    SettingLines {
        width: parent.width
        page: "Bar"
        without: ["bar.style"]
    }

    Section {
        width: parent.width
        title: qsTr("What's on the bar")
        help: qsTr("The arrows change the order. Past the end of a list, a widget moves on to the next one.")
    }
    Btn {
        text: qsTr("Move things around on the bar")
        icon: "edit"
        onClicked: Daemon.ask("shell", { action: "edit-bar", args: [] }, (answer, error) => page.problem = error ?? "")
    }
    Label {
        visible: page.problem !== ""
        width: parent.width
        text: page.problem
        color: Theme.hot
        wrapMode: Text.WordWrap
    }
    WidgetLists { width: parent.width }

    Section {
        visible: page.names.length > 0
        width: parent.width
        title: qsTr("Different on one monitor")
        help: qsTr("Everything here follows the settings above until you change it.")
    }
    Repeater {
        model: page.names
        MonitorBar {
            required property string modelData
            width: page.width
            output: modelData
        }
    }
}
