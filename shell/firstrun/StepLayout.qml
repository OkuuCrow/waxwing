// Step 2: the bar and the size of the text.

import QtQuick
import qs.tokens
import qs.parts

Column {
    id: step
    spacing: Theme.s3

    component Setting: Row {
        id: setting
        property string name: ""
        property string key: ""
        property var options: []
        width: parent.width
        Label {
            width: Math.round(150 * Theme.scale)
            height: Theme.control
            text: setting.name
        }
        Choice {
            label: setting.name
            options: setting.options
            current: Config.v[setting.key]
            onPicked: value => Daemon.set(setting.key, value)
        }
    }

    Setting {
        name: qsTr("Bar")
        key: "bar.edge"
        options: [{ value: "top", label: qsTr("At the top") }, { value: "bottom", label: qsTr("At the bottom") }]
    }
    Setting {
        name: qsTr("Workspaces")
        key: "workspaces.style"
        options: [
            { value: "candles", label: qsTr("Candles") },
            { value: "numbers", label: qsTr("Numbers") },
            { value: "strip", label: qsTr("Map of windows") }
        ]
    }
    Label {
        x: Math.round(150 * Theme.scale) + Theme.s3
        width: parent.width - x
        wrapMode: Text.WordWrap
        soft: true
        text: {
            switch (Config.v["workspaces.style"]) {
            case "candles":
                return qsTr("One candle per workspace. More windows make a taller candle, and the lit one is where you are.");
            case "numbers":
                return qsTr("One number per workspace.");
            case "strip":
                return qsTr("A small map of this workspace, with a block for every column.");
            }
            return "";
        }
    }
    Setting {
        name: qsTr("Text size")
        key: "look.text_scale"
        options: [
            { value: 1, label: "100%" },
            { value: 1.15, label: "115%" },
            { value: 1.3, label: "130%" },
            { value: 1.5, label: "150%" }
        ]
    }
}
