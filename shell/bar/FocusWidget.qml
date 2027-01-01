// Focus candles: how many you burnt today, or the one that's burning.
import QtQuick
import qs.tokens
import qs.parts

BarButton {
    id: button
    hue: 0
    panel: "focus"
    readonly property bool burning: Daemon.timer?.round !== undefined
    tip: burning ? (Daemon.timer.kind === "focus" ? qsTr("Focusing") : qsTr("Resting")) : qsTr("Focus")
    Row {
        spacing: 5
        height: parent.height
        TimerCandle { visible: button.burning; anchors.verticalCenter: parent.verticalCenter }
        Icon { visible: !button.burning; name: "candle"; color: button.tint; anchors.verticalCenter: parent.verticalCenter }
        Label {
            visible: !button.burning && Daemon.candles.today > 0
            text: Daemon.candles.today
            mono: true
            font.pixelSize: Theme.textBar
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
