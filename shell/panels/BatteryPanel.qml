// The battery: how it did today, how long it lasts, and how worn it is.

import QtQuick
import Quickshell.Services.UPower
import qs.tokens
import qs.parts
import qs.bar

Panel {
    id: panel
    name: "battery"
    panelWidth: Math.round(360 * Theme.scale)
    readonly property var battery: UPower.displayDevice
    readonly property bool here: battery?.isLaptopBattery ?? false
    property var info: null
    onOpened: {
        Daemon.ask("battery", {}, answer => info = answer);
    }
    // Twelve hours, with one point every ten minutes. Times when the
    // computer was off are empty.
    readonly property var points: {
        const list = info?.history ?? [];
        const now = Date.now() / 1000;
        const out = [];
        let at = 0;
        for (let i = 71; i >= 0; i--) {
            const time = now - i * 600;
            while (at < list.length - 1 && list[at + 1][0] <= time)
                at += 1;
            const one = list[at];
            const near = one && Math.abs(one[0] - time) < 1500;
            out.push(near ? { charge: one[1], plugged: one[2] } : null);
        }
        return out;
    }

    component Fact: Item {
        property string name: ""
        property string value: ""
        visible: value !== ""
        width: parent.width
        height: Math.round(24 * Theme.scale)
        Label { anchors.verticalCenter: parent.verticalCenter; soft: true; text: parent.name }
        Label { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: parent.value }
    }

    Column {
        width: parent.width
        spacing: Theme.s3
        Empty { visible: !panel.here; width: parent.width; text: qsTr("This computer has no battery.") }

        Item {
            visible: panel.here
            width: parent.width
            height: big.height
            Label {
                id: big
                text: Math.round((panel.battery?.percentage ?? 0) * 100) + "%"
                font.pixelSize: Math.round(44 * Theme.scale)
            }
            Column {
                anchors { left: big.right; leftMargin: Theme.s3; right: parent.right; verticalCenter: parent.verticalCenter }
                Label {
                    width: parent.width
                    bold: true
                    text: UPower.onBattery ? qsTr("On battery") : panel.battery?.state === UPowerDeviceState.Charging ? qsTr("Charging") : qsTr("Plugged in")
                }
                Label {
                    width: parent.width
                    soft: true
                    text: panel.battery?.timeToEmpty > 0 ? qsTr("About %1 left").arg(Format.length(panel.battery.timeToEmpty)) : panel.battery?.timeToFull > 0 ? qsTr("Full in about %1").arg(Format.length(panel.battery.timeToFull)) : ""
                }
            }
        }

        // ---- Today
        Column {
            visible: panel.here
            width: parent.width
            spacing: 3
            Row {
                id: chart
                width: parent.width
                height: Math.round(84 * Theme.scale)
                Repeater {
                    model: panel.points
                    Item {
                        required property var modelData
                        width: chart.width / 72
                        height: chart.height
                        Rectangle {
                            anchors.bottom: parent.bottom
                            width: Math.max(1, parent.width - 1)
                            height: parent.modelData ? Math.max(2, parent.height * parent.modelData.charge / 100) : 2
                            radius: 1
                            color: !parent.modelData ? Theme.line : parent.modelData.plugged ? Theme.good : parent.modelData.charge <= 20 ? Theme.hot : Theme.hue(1)
                        }
                    }
                }
            }
            Item {
                width: parent.width
                height: ago.height
                Label { id: ago; small: true; soft: true; text: qsTr("12 hours ago") }
                Label { anchors.right: parent.right; small: true; soft: true; text: qsTr("now") }
            }
        }
        Hairline { width: parent.width; visible: panel.here }

        // ---- Facts
        Column {
            visible: panel.here
            width: parent.width
            Fact { name: qsTr("Using"); value: panel.info?.watts ? panel.info.watts + " W" : "" }
            Fact {
                name: qsTr("Holds, compared to new")
                value: panel.info?.health ? panel.info.health + "%" : ""
            }
            Fact { name: qsTr("Times charged"); value: panel.info?.cycles ? String(panel.info.cycles) : "" }
            Fact { name: qsTr("Stops charging at"); value: panel.info?.limit && panel.info.limit < 100 ? panel.info.limit + "%" : "" }
        }
        Choice {
            visible: panel.here && Daemon.powerProfiles
            width: parent.width
            options: [
                { value: PowerProfile.PowerSaver, label: qsTr("Save power") },
                { value: PowerProfile.Balanced, label: qsTr("Balanced") },
                { value: PowerProfile.Performance, label: qsTr("Fast") }
            ].filter(one => one.value !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile)
            current: PowerProfiles.profile
            label: qsTr("Power mode")
            onPicked: value => PowerProfiles.profile = value
        }
    }
}
