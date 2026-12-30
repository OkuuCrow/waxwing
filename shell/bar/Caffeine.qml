// Keeps the computer awake.
import QtQuick
import qs.tokens
import qs.parts

BarButton {
    tip: Daemon.caffeine ? qsTr("Staying awake. Click to stop.") : qsTr("Keep awake")
    onClicked: Daemon.ask("caffeine")
    Icon { name: "coffee"; color: Daemon.caffeine ? Theme.ink : Theme.inkSoft; anchors.verticalCenter: parent.verticalCenter }
}
