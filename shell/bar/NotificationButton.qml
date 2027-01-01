// Opens the notifications.
import QtQuick
import qs.tokens
import qs.parts

BarButton {
    hue: 1
    tip: qsTr("Notifications")
    panel: "notifications"
    Icon { name: Shell.dnd ? "bell-off" : "bell"; color: tint; anchors.verticalCenter: parent.verticalCenter }
}
