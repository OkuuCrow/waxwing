// Switches game mode.
import QtQuick
import qs.tokens
import qs.parts

BarButton {
    hue: 4
    tip: Daemon.gameMode ? qsTr("Turn off game mode") : qsTr("Game mode")
    onClicked: Shell.toggleGameMode()
    Icon { name: "game"; color: Daemon.gameMode ? Theme.tip : tint; anchors.verticalCenter: parent.verticalCenter }
}
