// The timer as its own widget, for bars without a clock.
import QtQuick
import qs.tokens
import qs.parts

BarButton {
    visible: Daemon.timer !== null
    panel: "calendar"
    tip: qsTr("Timer")
    TimerCandle { anchors.verticalCenter: parent.verticalCenter }
}
