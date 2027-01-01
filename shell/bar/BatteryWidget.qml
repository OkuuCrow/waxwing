// The battery on its own, for people who want to see it all the time.
import QtQuick
import Quickshell.Services.UPower
import qs.tokens
import qs.parts

BarButton {
    id: button
    panel: "battery"
    readonly property var battery: UPower.displayDevice
    readonly property int percent: Math.round((battery?.percentage ?? 0) * 100)
    visible: battery?.isLaptopBattery ?? false
    tip: battery?.timeToEmpty > 0 ? qsTr("%1 left").arg(Format.length(battery.timeToEmpty)) : battery?.timeToFull > 0 ? qsTr("Full in %1").arg(Format.length(battery.timeToFull)) : qsTr("Battery")
    Row {
        spacing: 5
        height: parent.height
        BatteryMark {
            percent: button.percent
            charging: !UPower.onBattery
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
