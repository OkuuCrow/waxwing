// Picks a colour from anywhere on the screen and copies it.
import QtQuick
import qs.tokens
import qs.parts

BarButton {
    hue: 4
    tip: qsTr("Pick a colour")
    onClicked: Daemon.ask("colour.pick")
    Icon { name: "picker"; color: tint; anchors.verticalCenter: parent.verticalCenter }
}
