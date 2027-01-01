// Network, sound, Bluetooth and battery in one place. Opens quick settings.
// Only shows things this computer really has.

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import qs.tokens
import qs.parts

BarButton {
    id: button
    panel: "quick"
    tip: words.filter(w => w).join("\n")
    onScrolled: steps => Daemon.ask("volume", { what: steps > 0 ? "up" : "down" })
    onMiddleClicked: Daemon.ask("volume", { what: "mute" })

    function colour(number) {
        return Theme.lively === 0 ? Theme.ink : Theme.hue(number);
    }

    // ---- Network
    readonly property var devices: Networking.devices.values
    readonly property var wired: devices.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property var wifi: devices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var network: wifi?.networks.values.find(n => n.connected) ?? null
    readonly property string netIcon: {
        if (wired)
            return "ethernet";
        if (network)
            return network.signalStrength < 0.4 ? "wifi-weak" : "wifi";
        return devices.length > 0 ? "wifi-off" : "";
    }
    // ---- Sound
    readonly property var speaker: Pipewire.defaultAudioSink
    readonly property real loud: speaker?.audio?.volume ?? 0
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    readonly property string soundIcon: !speaker ? "" : speaker.audio?.muted || loud === 0 ? "volume-off" : loud < 0.4 ? "volume-low" : "volume"
    // ---- Battery
    readonly property var battery: UPower.displayDevice
    readonly property bool hasBattery: battery?.isLaptopBattery ?? false
    readonly property int percent: Math.round((battery?.percentage ?? 0) * 100)
    readonly property bool charging: battery?.state === UPowerDeviceState.Charging || battery?.state === UPowerDeviceState.FullyCharged

    readonly property var words: [
        wired ? qsTr("Wired network") : network ? network.name : devices.length > 0 ? qsTr("Not connected") : "",
        speaker ? qsTr("Volume %1%").arg(Math.round(loud * 100)) : "",
        hasBattery ? qsTr("Battery %1%").arg(percent) + (charging ? ", " + qsTr("charging") : battery.timeToEmpty > 0 ? ", " + qsTr("%1 left").arg(Format.length(battery.timeToEmpty)) : "") : ""
    ]

    Row {
        spacing: Theme.s2 + 1
        height: parent.height
        Repeater {
            model: [
                { icon: button.netIcon, color: button.netIcon === "wifi-off" ? Theme.tail : button.colour(3) },
                { icon: Bluetooth.defaultAdapter?.enabled && Bluetooth.devices.values.some(d => d.connected) ? "bluetooth" : "", color: button.colour(3) },
                { icon: button.soundIcon, color: button.soundIcon === "volume-off" ? Theme.inkSoft : button.colour(4) },
                { icon: Daemon.caffeine ? "coffee" : "", color: button.colour(1) },
                { icon: Daemon.nightlight ? "nightlight" : "", color: button.colour(1) }
            ].filter(item => item.icon)
            Icon {
                required property var modelData
                name: modelData.icon
                color: modelData.color
                anchors.verticalCenter: parent.verticalCenter
            }
        }
        BatteryMark {
            visible: button.hasBattery
            percent: button.percent
            charging: button.charging
            anchors.verticalCenter: parent.verticalCenter
        }
        // If there's nothing at all to show, there still needs to be a button.
        Icon {
            visible: button.netIcon === "" && button.soundIcon === "" && !button.hasBattery
            name: "settings"
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
