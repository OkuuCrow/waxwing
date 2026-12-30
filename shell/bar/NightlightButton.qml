// Night light.
import QtQuick
import qs.tokens
import qs.parts

BarButton {
    tip: qsTr("Night light")
    onClicked: Daemon.ask("nightlight")
    Icon { name: "nightlight"; color: Daemon.nightlight ? Theme.ink : Theme.inkSoft; anchors.verticalCenter: parent.verticalCenter }
}
