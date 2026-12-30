// One reading, like "CPU 12% 54°". The numbers have a fixed width so the
// bar doesn't wobble when they change.

import QtQuick
import qs.tokens
import qs.parts

Row {
    id: reading
    property var info: ({})
    readonly property bool warn: (info.high || info.hot) ?? false
    readonly property bool asGraph: Config.v["system.style"] === "graph"
    property var history: []
    spacing: 5

    // Remember the last few numbers for the graph.
    Connections {
        target: Daemon
        enabled: reading.asGraph
        function onSensorsChanged() {
            reading.history = reading.history.concat([reading.info.percent ?? 0]).slice(-24);
        }
    }

    Icon {
        visible: reading.warn
        name: "warning"
        color: Theme.warn
        size: 13
        anchors.verticalCenter: parent.verticalCenter
    }
    Label {
        text: reading.info.name ?? ""
        soft: true
        font.pixelSize: Theme.textSmall
        anchors.verticalCenter: parent.verticalCenter
    }
    Graph {
        visible: reading.asGraph
        width: 40
        height: 16
        count: 24
        values: reading.history
        color: reading.warn ? Theme.warn : Theme.inkSoft
        filled: true
        anchors.verticalCenter: parent.verticalCenter
    }
    Label {
        visible: !reading.asGraph
        TextMetrics { id: widest; font: number.font; text: reading.info.wide ?? "" }
        id: number
        text: reading.info.text ?? ""
        mono: true
        font.pixelSize: Theme.textBar
        width: Math.max(Math.ceil(widest.advanceWidth), implicitWidth)
        horizontalAlignment: Text.AlignRight
        elide: Text.ElideNone
        color: reading.info.high ? Theme.warn : Theme.ink
        anchors.verticalCenter: parent.verticalCenter
    }
    Label {
        visible: reading.info.temp !== null && reading.info.temp !== undefined
        text: Format.temp(reading.info.temp)
        mono: true
        font.pixelSize: Theme.textBar
        color: reading.info.hot ? Theme.warn : Theme.inkSoft
        elide: Text.ElideNone
        anchors.verticalCenter: parent.verticalCenter
    }
}
