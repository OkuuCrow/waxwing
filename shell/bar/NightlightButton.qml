// Night light.
import QtQuick
import qs.tokens
import qs.parts

BarButton {
    hue: 1
    tip: qsTr("Night light")
    onClicked: Daemon.ask("nightlight")
    Icon { name: "nightlight"; color: Daemon.nightlight ? tint : Theme.inkSoft; anchors.verticalCenter: parent.verticalCenter }
}
