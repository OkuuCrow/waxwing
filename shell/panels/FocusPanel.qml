// Focus candles. The big one burns down while you work. The small ones are
// how many you burnt this week.

import QtQuick
import qs.tokens
import qs.parts
import qs.bar

Panel {
    id: panel
    name: "focus"
    panelWidth: Math.round(360 * Theme.scale)
    readonly property var timer: Daemon.timer?.round !== undefined ? Daemon.timer : null
    readonly property bool resting: timer?.kind === "rest"
    readonly property var candles: Daemon.candles
    readonly property int most: Math.max(4, ...(candles.week ?? []).map(day => day.count))
    property real remaining: 0
    readonly property real part: timer ? Math.max(0, Math.min(1, remaining / timer.length)) : 1

    Timer {
        interval: 1000
        repeat: true
        running: panel.timer !== null && panel.wanted
        triggeredOnStart: true
        onTriggered: panel.remaining = panel.timer.ends - Date.now() / 1000
    }

    Column {
        width: parent.width
        spacing: Theme.s3

        // ---- The candle
        Item {
            width: parent.width
            height: Math.round(190 * Theme.scale)
            Item {
                id: candle
                width: Math.round(56 * Theme.scale)
                height: parent.height
                anchors.horizontalCenter: parent.horizontalCenter
                readonly property real tall: Math.round(118 * Theme.scale)
                // The plate it stands on
                Rectangle { anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } width: parent.width * 1.9; height: 8; radius: 4; color: Theme.raised }
                Rectangle {
                    id: wax
                    anchors { bottom: parent.bottom; bottomMargin: 6; horizontalCenter: parent.horizontalCenter }
                    width: parent.width
                    height: 14 + candle.tall * (panel.resting ? 1 - panel.part : panel.part)
                    radius: 8
                    color: panel.resting ? Theme.blend(Theme.wax, Theme.good, 0.4) : Theme.wax
                    Behavior on height { NumberAnimation { duration: Theme.ms(900); easing.type: Easing.OutCubic } }
                    // Wax that ran down the side
                    Repeater {
                        model: [[0.08, 0.34, 9], [0.62, 0.5, 11], [0.86, 0.22, 7]]
                        Rectangle {
                            required property var modelData
                            x: wax.width * modelData[0]
                            y: 3
                            width: modelData[2]
                            height: Math.max(width, (wax.height - 6) * modelData[1])
                            radius: width / 2
                            color: Theme.blend(wax.color, Theme.tip, 0.16)
                        }
                    }
                }
                Rectangle { anchors { bottom: wax.top; bottomMargin: -2; horizontalCenter: wax.horizontalCenter } width: 3; height: 11; radius: 1.5; color: Theme.inkSoft }
                FlameShape {
                    visible: Theme.flames && panel.timer !== null && !panel.resting
                    anchors { bottom: wax.top; bottomMargin: 5; horizontalCenter: wax.horizontalCenter }
                    width: Math.round(24 * Theme.scale)
                    height: Math.round(38 * Theme.scale)
                    transformOrigin: Item.Bottom
                    SequentialAnimation on scale {
                        loops: Animation.Infinite
                        running: panel.wanted && Theme.playful && Theme.flicker && panel.timer !== null
                        NumberAnimation { to: 1.08; duration: 420; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 0.95; duration: 560; easing.type: Easing.InOutSine }
                    }
                }
            }
        }
        Column {
            width: parent.width
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: panel.timer ? Format.clock(panel.remaining) : qsTr("%1 min").arg(Config.v["calendar.focus_minutes"] ?? 25)
                font.pixelSize: Math.round(34 * Theme.scale)
                mono: true
            }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                soft: true
                text: !panel.timer ? qsTr("One candle") : panel.resting ? qsTr("Rest. Look out of a window.") : qsTr("Candle %1 of %2").arg(panel.timer.round).arg(panel.timer.rounds)
            }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.s2
            Btn {
                visible: panel.timer === null
                primary: true
                icon: "candle"
                text: qsTr("Light it")
                onClicked: Daemon.ask("timer.start", { kind: "focus", seconds: (Config.v["calendar.focus_minutes"] ?? 25) * 60 })
            }
            Btn { visible: panel.timer !== null; text: qsTr("Blow it out"); onClicked: Daemon.ask("timer.stop") }
            Btn { visible: panel.timer !== null; flat: true; icon: "next"; text: panel.resting ? qsTr("Next candle") : qsTr("Rest now"); onClicked: Daemon.ask("focus.skip") }
        }
        Hairline { width: parent.width }

        // ---- The shelf: one small candle for each one you burnt
        Row {
            id: shelf
            width: parent.width
            height: Math.round(76 * Theme.scale)
            Repeater {
                model: panel.candles.week ?? []
                Item {
                    id: day
                    required property var modelData
                    required property int index
                    width: shelf.width / 7
                    height: shelf.height
                    Accessible.role: Accessible.StaticText
                    Accessible.name: name.text + ", " + modelData.count
                    Column {
                        anchors { bottom: name.top; bottomMargin: 3; horizontalCenter: parent.horizontalCenter }
                        spacing: 2
                        Repeater {
                            model: Math.min(day.modelData.count, 8)
                            Rectangle {
                                width: Math.round(day.width * 0.44)
                                height: Math.max(3, Math.round((shelf.height - name.height) / Math.max(5, Math.min(8, panel.most))) - 2)
                                radius: 2
                                color: day.index === 6 ? Theme.tip : Theme.blend(Theme.raised, Theme.tip, 0.45)
                            }
                        }
                    }
                    Label {
                        id: name
                        anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
                        small: true
                        soft: day.index !== 6
                        text: new Date(day.modelData.day + "T12:00").toLocaleDateString(Qt.locale(), "ddd")
                    }
                }
            }
        }
        Label {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            soft: true
            small: true
            text: {
                const parts = [panel.candles.today === 1 ? qsTr("1 candle today") : qsTr("%1 candles today").arg(panel.candles.today)];
                if (panel.candles.streak > 1)
                    parts.push(qsTr("%1 days in a row").arg(panel.candles.streak));
                return parts.join("  ·  ");
            }
        }
    }
}
