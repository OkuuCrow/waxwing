// The timer and the candle focus timer.

import QtQuick
import qs.tokens
import qs.parts

Column {
    id: root
    spacing: Theme.s1
    property real remaining: 0
    readonly property var timer: Daemon.timer

    Timer {
        interval: 1000
        repeat: true
        running: root.timer !== null && root.visible
        triggeredOnStart: true
        onTriggered: root.remaining = root.timer.ends - Date.now() / 1000
    }

    function start(kind, minutes) {
        Daemon.ask("timer.start", { kind: kind, seconds: Math.round(minutes * 60), label: "" });
    }

    // ---- Nothing running: ways to start one
    Item {
        visible: root.timer === null
        width: parent.width
        height: Theme.control
        Btn {
            text: qsTr("Focus for %1 min").arg(Config.v["calendar.focus_minutes"] ?? 25)
            icon: "candle"
            onClicked: root.start("focus", Config.v["calendar.focus_minutes"] ?? 25)
        }
        Field {
            anchors.right: parent.right
            width: Math.round(118 * Theme.scale)
            hint: qsTr("Timer, min")
            input.inputMethodHints: Qt.ImhDigitsOnly
            input.validator: DoubleValidator { bottom: 0.1; top: 1440 }
            onAccepted: words => {
                const minutes = parseFloat(words.replace(",", "."));
                if (minutes > 0)
                    root.start("timer", minutes);
                text = "";
            }
        }
    }
    // ---- One is running: a candle that burns down
    Item {
        visible: root.timer !== null
        width: parent.width
        height: 62
        Item {
            id: candle
            width: 26
            height: parent.height
            readonly property real part: root.timer ? Math.max(0, Math.min(1, root.remaining / root.timer.length)) : 0
            Rectangle {
                id: wax
                anchors.bottom: parent.bottom
                width: 18
                height: 6 + 34 * candle.part
                radius: 4
                color: Theme.ink
            }
            Rectangle {
                anchors { bottom: wax.top; bottomMargin: 2; horizontalCenter: wax.horizontalCenter }
                width: 11
                height: 15
                radius: 6
                topLeftRadius: 2
                color: Theme.tip
            }
        }
        Column {
            anchors { left: candle.right; leftMargin: Theme.s2; verticalCenter: parent.verticalCenter }
            Label { text: Format.clock(root.remaining); heading: true; mono: true }
            Label { soft: true; small: true; text: root.timer?.kind === "focus" ? qsTr("Focusing") : qsTr("Timer") }
        }
        Btn {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            text: qsTr("Stop")
            onClicked: Daemon.ask("timer.stop")
        }
    }
}
