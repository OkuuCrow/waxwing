// Keeps the computer awake.
import QtQuick
import qs.tokens
import qs.parts

BarButton {
    hue: 1
    tip: Daemon.caffeine ? qsTr("Staying awake. Click to stop.") : qsTr("Keep awake")
    onClicked: Daemon.ask("caffeine")
    Icon { name: "coffee"; color: Daemon.caffeine ? tint : Theme.inkSoft; anchors.verticalCenter: parent.verticalCenter }
}
