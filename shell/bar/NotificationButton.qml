// Opens the notifications.
import QtQuick
import qs.tokens
import qs.parts

BarButton {
    tip: qsTr("Notifications")
    panel: "notifications"
    Icon { name: Shell.dnd ? "bell-off" : "bell"; color: Theme.ink; anchors.verticalCenter: parent.verticalCenter }
}
