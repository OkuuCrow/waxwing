// Step 1: light or dark, and a wallpaper.

import QtQuick
import qs.tokens
import qs.parts

Column {
    id: step
    spacing: Theme.s2

    // [{ path, name, by, licence }]
    property var pictures: []
    property string pointedAt: ""
    readonly property string current: Daemon.wallpaper.path
    readonly property var shown: pictures.find(p => p.path === (pointedAt || current)) ?? null
    Component.onCompleted: Daemon.ask("wallpaper.list", {}, answer => pictures = (answer ?? []).slice(0, 6))

    Choice {
        x: -Theme.s3
        label: qsTr("Light or dark")
        options: [
            { value: "dark", label: qsTr("Dark") },
            { value: "light", label: qsTr("Light") },
            { value: "sunset", label: qsTr("Light by day, dark by night") }
        ]
        current: Config.v["colour.mode"]
        onPicked: value => Daemon.set("colour.mode", value)
    }

    Grid {
        id: grid
        width: parent.width
        columns: 3
        spacing: Theme.s2
        readonly property real cellWidth: (width - spacing * 2) / 3
        // As tall as they can be with everything else still fitting.
        readonly property real cellHeight: Math.min(cellWidth * 0.62, (step.height - Theme.control * 2 - Theme.s2 * 4) / 2)
        Repeater {
            model: step.pictures
            Picture {
                required property var modelData
                width: grid.cellWidth
                height: grid.cellHeight
                path: modelData.path
                name: modelData.name
                chosen: modelData.path === step.current
                onPicked: Daemon.ask("wallpaper.set", { path: modelData.path })
                onPointed: inside => step.pointedAt = inside ? modelData.path : ""
            }
        }
    }
    Label {
        width: parent.width
        text: !step.shown ? "" : step.shown.by ? qsTr("%1, by %2").arg(step.shown.name).arg(step.shown.by) : step.shown.name
        soft: true
        small: true
    }
}
