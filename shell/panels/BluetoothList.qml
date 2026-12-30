// Bluetooth things: yours first, then new ones nearby.

import QtQuick
import Quickshell.Bluetooth
import qs.tokens
import qs.parts

Column {
    id: root
    property var adapter
    onVisibleChanged: if (adapter) adapter.discovering = visible

    readonly property var devices: (adapter?.devices.values ?? [])
        // Skip ones without a name. They only show an address nobody knows.
        .filter(d => d.name && !/^([0-9A-F]{2}[-:]){5}/i.test(d.name))
        .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || a.name.localeCompare(b.name)).slice(0, 12)

    function iconFor(device) {
        const kind = device.icon ?? "";
        return kind.includes("audio") ? "headphones" : kind.includes("keyboard") ? "keyboard" : "bluetooth";
    }
    Repeater {
        model: root.visible ? root.devices : []
        ListItem {
            id: entry
            required property var modelData
            width: root.width
            icon: root.iconFor(modelData)
            title: modelData.name
            marked: modelData.connected
            detail: {
                if (modelData.pairing)
                    return qsTr("Pairing...");
                if (modelData.state === BluetoothDeviceState.Connecting)
                    return qsTr("Connecting...");
                const battery = modelData.batteryAvailable ? qsTr("battery %1%").arg(Math.round(modelData.battery * 100)) : "";
                if (modelData.connected)
                    return [qsTr("Connected"), battery].filter(t => t).join(", ");
                return modelData.paired ? "" : qsTr("New");
            }
            onClicked: {
                if (modelData.connected)
                    modelData.disconnect();
                else if (modelData.paired)
                    modelData.connect();
                else
                    modelData.pair();
            }
            IconButton {
                visible: entry.modelData.paired && entry.hovered
                icon: "trash"
                label: qsTr("Forget %1").arg(entry.modelData.name)
                onClicked: entry.modelData.forget()
            }
        }
    }
    Label {
        visible: root.devices.length === 0
        height: Theme.control
        leftPadding: Theme.s2
        soft: true
        text: qsTr("Looking for devices...")
    }
}
