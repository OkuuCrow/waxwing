// One reading, like "CPU 12% 54°". The numbers have a fixed width so the
// bar doesn't wobble when they change.

import QtQuick
import qs.tokens
import qs.parts

Row {
    id: reading
    property var info: ({})
    readonly property bool warn: (info.high || info.hot) ?? false
    readonly property string style: Config.v["system.style"] ?? "number"
    readonly property bool asGraph: style === "graph"
    property int hue: 0
    readonly property color tint: warn ? Theme.warn : Theme.lively === 0 ? Theme.inkSoft : Theme.hue(hue)
    // The number slides to its new value.
    property real level: Math.max(0, Math.min(100, info.percent ?? 0)) / 100
    // Only when there's something to see, because every moving thing costs power.
    Behavior on level { enabled: !Theme.still && (reading.style === "ring" || reading.style === "jar"); NumberAnimation { duration: Theme.ms(200); easing.type: Easing.OutCubic } }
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
        color: Theme.lively === 2 ? reading.tint : Theme.inkSoft
        font.pixelSize: Theme.textSmall
        anchors.verticalCenter: parent.verticalCenter
    }
    Graph {
        visible: reading.asGraph
        width: 40
        height: 16
        count: 24
        values: reading.history
        color: reading.tint
        filled: true
        anchors.verticalCenter: parent.verticalCenter
    }
    // ---- A ring that fills up
    Canvas {
        id: ring
        visible: reading.style === "ring"
        width: 18
        height: 18
        anchors.verticalCenter: parent.verticalCenter
        readonly property color line: Theme.line
        readonly property color fill: reading.tint
        readonly property real level: reading.level
        onLevelChanged: if (visible) requestPaint()
        onFillChanged: requestPaint()
        onPaint: {
            const paint = getContext("2d");
            paint.reset();
            paint.lineWidth = 3;
            paint.lineCap = "round";
            const draw = (color, part) => {
                paint.strokeStyle = color;
                paint.beginPath();
                paint.arc(9, 9, 7, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * part);
                paint.stroke();
            };
            draw(line, 1);
            draw(fill, Math.max(0.02, level));
        }
    }
    // ---- A jar with something in it
    Item {
        visible: reading.style === "jar"
        width: 13
        height: 20
        anchors.verticalCenter: parent.verticalCenter
        Rectangle { x: 2.5; width: 8; height: 3; radius: 1; color: Theme.inkSoft }
        Rectangle {
            y: 4
            width: 13
            height: 16
            radius: 4
            color: Qt.alpha(Theme.line, 0.6)
            border.width: 1
            border.color: Theme.inkSoft
            Rectangle {
                anchors { bottom: parent.bottom; left: parent.left; right: parent.right; margins: 2 }
                height: Math.max(2, (parent.height - 4) * reading.level)
                radius: 2.5
                color: reading.tint
            }
        }
    }
    Label {
        visible: reading.style === "number"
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
