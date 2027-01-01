// USB sticks and cards. It's only there when one is plugged in.
import QtQuick
import qs.tokens
import qs.parts

BarButton {
    hue: 3
    visible: Daemon.drives.length > 0 || Shell.editingBar || open
    panel: "drives"
    tip: Daemon.drives.map(drive => drive.name).join(", ") || qsTr("Drives")
    Icon { name: "usb"; color: tint; anchors.verticalCenter: parent.verticalCenter }
}
