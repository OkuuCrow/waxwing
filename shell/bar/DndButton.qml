// Do Not Disturb.
import QtQuick
import qs.tokens
import qs.parts

BarButton {
    hue: 1
    tip: Shell.dnd ? qsTr("Do Not Disturb is on") : qsTr("Do Not Disturb")
    onClicked: Daemon.set("notifications.dnd", !Config.v["notifications.dnd"])
    Icon { name: Shell.dnd ? "bell-off" : "bell"; color: Shell.dnd ? Theme.inkSoft : tint; anchors.verticalCenter: parent.verticalCenter }
}
