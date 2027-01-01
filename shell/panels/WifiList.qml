// Wi-Fi networks nearby. Strongest first, the connected one on top.

import QtQuick
import Quickshell.Networking
import qs.tokens
import qs.parts

Column {
    id: root
    property var device
    property var asking: null       // the network we need a password for
    property string problem: ""
    property var shared: null       // { name, rows } while a QR code is showing
    // Only look for networks while the list is open. It uses power.
    onVisibleChanged: {
        if (device)
            device.scannerEnabled = visible;
        asking = null;
        problem = "";
        shared = null;
    }
    function share(name) {
        if (shared?.name === name) {
            shared = null;
            return;
        }
        Daemon.ask("wifi.share", { name: name }, (rows, error) => {
            problem = error ?? "";
            shared = rows ? { name: name, rows: rows } : null;
        });
    }

    readonly property var networks: {
        const seen = [];
        const sorted = (device?.networks.values ?? []).slice().sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength));
        // The same network can show up once for each access point.
        return sorted.filter(n => n.name && !seen.includes(n.name) && seen.push(n.name)).slice(0, 12);
    }
    function use(network) {
        problem = "";
        if (network.connected)
            network.disconnect();
        else if (network.known || network.security === WifiSecurityType.Open)
            network.connect();
        else
            asking = asking === network ? null : network;
    }

    Repeater {
        model: root.visible ? root.networks : []
        Column {
            id: entry
            required property var modelData
            width: root.width
            ListItem {
                width: parent.width
                icon: entry.modelData.signalStrength < 0.4 ? "wifi-weak" : "wifi"
                title: entry.modelData.name
                detail: entry.modelData.stateChanging ? qsTr("Connecting...") : entry.modelData.connected ? qsTr("Connected. Click to disconnect.") : ""
                marked: entry.modelData.connected
                onClicked: root.use(entry.modelData)
                Icon {
                    visible: entry.modelData.security !== WifiSecurityType.Open
                    name: "lock"
                    size: 12
                    color: Theme.inkSoft
                    anchors.verticalCenter: parent.verticalCenter
                }
                IconButton {
                    visible: entry.modelData.connected
                    icon: "qr"
                    label: qsTr("Share %1").arg(entry.modelData.name)
                    onClicked: root.share(entry.modelData.name)
                }
                IconButton {
                    visible: entry.modelData.known && !entry.modelData.connected
                    icon: "trash"
                    label: qsTr("Forget %1").arg(entry.modelData.name)
                    onClicked: entry.modelData.forget()
                }
            }
            Connections {
                target: entry.modelData
                function onConnectionFailed(reason) {
                    root.problem = qsTr("Couldn't join %1. Check the password and try again.").arg(entry.modelData.name);
                    root.asking = entry.modelData;
                }
            }
            Column {
                visible: root.shared?.name === entry.modelData.name
                width: parent.width
                spacing: Theme.s2
                topPadding: Theme.s1
                bottomPadding: Theme.s2
                QrCode { anchors.horizontalCenter: parent.horizontalCenter; rows: root.shared?.rows ?? [] }
                Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; soft: true; small: true; text: qsTr("Point a phone's camera at this to join.") }
            }
            Row {
                visible: root.asking === entry.modelData
                onVisibleChanged: if (visible) password.focusNow()
                x: Theme.s2
                spacing: Theme.s1
                bottomPadding: Theme.s2
                Field {
                    id: password
                    width: root.width - join.width - Theme.s2 * 2 - Theme.s1
                    secret: true
                    hint: qsTr("Password")
                    onAccepted: join.clicked()
                }
                Btn {
                    id: join
                    text: qsTr("Join")
                    primary: true
                    onClicked: {
                        entry.modelData.connectWithPsk(password.text);
                        password.text = "";
                        root.asking = null;
                    }
                }
            }
        }
    }
    Label {
        visible: root.problem !== ""
        width: parent.width
        leftPadding: Theme.s2
        wrapMode: Text.WordWrap
        color: Theme.hot
        small: true
        text: root.problem
    }
    Label {
        visible: root.networks.length === 0
        height: Theme.control
        leftPadding: Theme.s2
        soft: true
        text: qsTr("Looking for networks...")
    }
}
