// Shows a keyboard on the screen, for touch.
import QtQuick
import qs.tokens
import qs.parts

BarButton {
    hue: 2
    tip: qsTr("On-screen keyboard")
    onClicked: Daemon.ask("keyboard")
    Icon { name: "keyboard"; color: Daemon.keyboard ? Theme.tip : tint; anchors.verticalCenter: parent.verticalCenter }
}
