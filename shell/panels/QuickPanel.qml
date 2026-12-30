// Quick settings: network, Bluetooth, sound, brightness and the switches
// people reach for most.

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import qs.tokens
import qs.parts

Panel {
    id: panel
    name: "quick"
    panelWidth: Math.round(380 * Math.max(1, Theme.scale * 0.92))
    // Which list is open: "", "wifi", "bluetooth", "speaker", "mic" or "apps"
    property string list: ""
    onOpened: list = ""
    function flip(name) {
        list = list === name ? "" : name;
    }

    readonly property var speaker: Pipewire.defaultAudioSink
    readonly property var mic: Pipewire.defaultAudioSource
    PwObjectTracker { objects: [panel.speaker, panel.mic] }

    readonly property var devices: Networking.devices.values
    readonly property var wifi: devices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wired: devices.find(d => d.type === DeviceType.Wired) ?? null
    readonly property var network: wifi?.networks.values.find(n => n.connected) ?? null
    readonly property var adapter: Bluetooth.defaultAdapter

    ScrollBox {
        width: parent.width
        height: Math.min(contentHeight, panel.room - Theme.s4 * 2)
        Column {
            width: parent.width
            spacing: Theme.s1

            // ================================================= network
            QuickRow {
                visible: panel.wifi !== null
                icon: panel.network ? "wifi" : "wifi-off"
                title: qsTr("Wi-Fi")
                detail: !Networking.wifiEnabled ? qsTr("Off") : panel.network ? panel.network.name : qsTr("Not connected")
                open_: panel.list === "wifi"
                hasSwitch: true
                on: Networking.wifiEnabled
                onFlipped: Networking.wifiEnabled = !Networking.wifiEnabled
                onOpened: panel.flip("wifi")
            }
            WifiList {
                visible: panel.list === "wifi" && Networking.wifiEnabled
                width: parent.width
                device: panel.wifi
            }
            QuickRow {
                visible: panel.wired !== null
                icon: "ethernet"
                title: qsTr("Wired")
                detail: panel.wired?.connected ? qsTr("Connected") : panel.wired?.hasLink ? qsTr("Not connected") : qsTr("No cable")
                canOpen: false
            }

            // ================================================= Bluetooth
            QuickRow {
                visible: panel.adapter !== null
                icon: panel.adapter?.enabled ? "bluetooth" : "bluetooth-off"
                title: qsTr("Bluetooth")
                detail: {
                    if (!panel.adapter?.enabled)
                        return qsTr("Off");
                    const names = Bluetooth.devices.values.filter(d => d.connected).map(d => d.name);
                    return names.length > 0 ? names.join(", ") : qsTr("Nothing connected");
                }
                open_: panel.list === "bluetooth"
                hasSwitch: true
                on: panel.adapter?.enabled ?? false
                onFlipped: panel.adapter.enabled = !panel.adapter.enabled
                onOpened: panel.flip("bluetooth")
            }
            BluetoothList {
                visible: panel.list === "bluetooth" && (panel.adapter?.enabled ?? false)
                width: parent.width
                adapter: panel.adapter
            }

            Item { width: 1; height: Theme.s1 }

            // ================================================= sound
            SoundSlider {
                visible: panel.speaker !== null
                width: parent.width
                node: panel.speaker
                icon: panel.speaker?.audio?.muted ? "volume-off" : "volume"
                label: qsTr("Volume")
                open_: panel.list === "speaker"
                onOpened: panel.flip("speaker")
            }
            SoundList {
                visible: panel.list === "speaker"
                width: parent.width
                speakers: true
            }
            SoundSlider {
                visible: panel.mic !== null
                width: parent.width
                node: panel.mic
                icon: panel.mic?.audio?.muted ? "mic-off" : "mic"
                label: qsTr("Microphone")
                open_: panel.list === "mic"
                onOpened: panel.flip("mic")
            }
            SoundList {
                visible: panel.list === "mic"
                width: parent.width
                speakers: false
            }
            Label {
                visible: panel.speaker === null
                width: parent.width
                height: Theme.control
                soft: true
                text: qsTr("No sound device. Is PipeWire running?")
            }

            // ================================================= brightness
            Item {
                visible: Daemon.brightness !== null
                width: parent.width
                height: Theme.control
                Icon { id: sun; x: Theme.s2 + 2; name: "brightness"; color: Theme.inkSoft; anchors.verticalCenter: parent.verticalCenter }
                Slider {
                    anchors { left: sun.right; leftMargin: Theme.s3; right: parent.right; rightMargin: Theme.control + 4; verticalCenter: parent.verticalCenter }
                    label: qsTr("Brightness")
                    from: 0.01
                    value: Daemon.brightness?.value ?? 0
                    onMoved: value => Daemon.ask("brightness", { what: "set", value: value })
                }
            }
            MonitorBrightness { width: parent.width; showing: panel.wanted }

            Item { width: 1; height: Theme.s1 }
            Hairline { width: parent.width }
            Item { width: 1; height: Theme.s1 }

            // ================================================= switches
            Grid {
                width: parent.width
                columns: 2
                columnSpacing: Theme.s1
                rowSpacing: Theme.s1
                Repeater {
                    model: [
                        { icon: Shell.dnd ? "bell-off" : "bell", text: qsTr("Do Not Disturb"), on: Config.v["notifications.dnd"], run: () => Daemon.set("notifications.dnd", !Config.v["notifications.dnd"]) },
                        { icon: "moon", text: qsTr("Dark mode"), on: Theme.dark, run: () => Daemon.set("colour.mode", Theme.dark ? "light" : "dark") },
                        { icon: "nightlight", text: qsTr("Night light"), on: Daemon.nightlight, run: () => Daemon.ask("nightlight") },
                        { icon: "coffee", text: qsTr("Keep awake"), on: Daemon.caffeine, run: () => Daemon.ask("caffeine") }
                    ]
                    QuickSwitch {
                        required property var modelData
                        width: (parent.width - Theme.s1) / 2
                        icon: modelData.icon
                        text: modelData.text
                        on: modelData.on ?? false
                        onClicked: modelData.run()
                    }
                }
            }
            Choice {
                visible: Daemon.powerProfiles && (UPower.displayDevice?.isLaptopBattery ?? false)
                label: qsTr("Power profile")
                options: [{ value: PowerProfile.PowerSaver, label: qsTr("Saver") }, { value: PowerProfile.Balanced, label: qsTr("Balanced") }]
                    .concat(PowerProfiles.hasPerformanceProfile ? [{ value: PowerProfile.Performance, label: qsTr("Fast") }] : [])
                current: PowerProfiles.profile
                onPicked: value => PowerProfiles.profile = value
            }

            Item { width: 1; height: Theme.s1 }
            Hairline { width: parent.width }

            // ================================================= bottom row
            Item {
                width: parent.width
                height: Theme.control + Theme.s1
                Label {
                    anchors { left: parent.left; leftMargin: Theme.s2; verticalCenter: parent.verticalCenter }
                    visible: UPower.displayDevice?.isLaptopBattery ?? false
                    soft: true
                    text: {
                        const battery = UPower.displayDevice;
                        const percent = Math.round((battery?.percentage ?? 0) * 100) + "%";
                        if (battery?.timeToFull > 0)
                            return percent + ", " + qsTr("full in %1").arg(Format.length(battery.timeToFull));
                        if (battery?.timeToEmpty > 0)
                            return percent + ", " + qsTr("%1 left").arg(Format.length(battery.timeToEmpty));
                        return percent;
                    }
                }
                Row {
                    anchors { right: parent.right; bottom: parent.bottom }
                    IconButton { icon: "screenshot"; label: qsTr("Take a screenshot"); onClicked: { Shell.panel = ""; shot.restart(); } }
                    IconButton { icon: "settings"; label: qsTr("Settings"); onClicked: { Shell.panel = ""; Quickshell.execDetached(["waxwing", "settings"]); } }
                    IconButton { icon: "lock"; label: qsTr("Lock"); onClicked: { Shell.panel = ""; Daemon.ask("lock"); } }
                    IconButton { icon: "power"; label: qsTr("Shut down, restart, log out"); onClicked: { Shell.panel = ""; Shell.powerMenu = true; } }
                }
            }
        }
    }
    // Wait for the panel to close, so it isn't in the picture.
    Timer { id: shot; interval: 250; onTriggered: Daemon.ask("screenshot", { what: "area" }) }
}
