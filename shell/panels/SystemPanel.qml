// Everything about how hard the computer is working.

import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.tokens
import qs.parts

Panel {
    id: panel
    name: "system"
    panelWidth: Math.round(500 * Math.max(1, Theme.scale * 0.92))
    readonly property var info: Daemon.sensors

    // Ask for the detailed readings only while this is open.
    onWantedChanged: Daemon.ask("sensors.watch", { on: wanted })
    onOpened: Daemon.ask("sensors.watch", { on: true })

    // ---- Two minutes of history. One reading a second while open.
    property var cpuHistory: []
    property var ramHistory: []
    property var gpuHistory: ({})
    Connections {
        target: Daemon
        function onSensorsChanged() {
            const add = (list, value) => (list ?? []).concat([value ?? 0]).slice(-120);
            panel.cpuHistory = add(panel.cpuHistory, panel.info.cpu?.use);
            panel.ramHistory = add(panel.ramHistory, panel.info.ram?.use);
            const gpus = {};
            (panel.info.gpus ?? []).forEach((gpu, i) => gpus[i] = add(panel.gpuHistory[i], gpu.use));
            panel.gpuHistory = gpus;
        }
    }

    ScrollBox {
        width: parent.width
        height: Math.min(contentHeight, panel.room - Theme.s4 * 2)
        Column {
            width: parent.width
            spacing: Theme.s3

            // ================================================= CPU
            Meter {
                width: parent.width
                title: qsTr("CPU")
                hue: 1
                detail: (panel.info.cpu?.name ?? "").replace(/\(R\)|\(TM\)|CPU|[0-9]+-Core Processor|Processor/g, "").replace(/ +/g, " ").trim()
                value: (panel.info.cpu?.use ?? 0) + "%"
                temp: panel.info.cpu?.temp
                history: panel.cpuHistory
                warn: panel.info.cpu?.use >= Config.v["system.warn_use"] || panel.info.cpu?.temp >= Config.v["system.warn_cpu"]
                // One small bar for each core.
                Row {
                    id: cores
                    width: parent.width
                    height: Math.round(20 * Theme.scale)
                    spacing: 2
                    readonly property var list: panel.info.cpu?.cores ?? []
                    Repeater {
                        model: cores.list.length
                        Item {
                            required property int index
                            width: (cores.width - (cores.list.length - 1) * 2) / Math.max(1, cores.list.length)
                            height: Math.round(20 * Theme.scale)
                            Rectangle { anchors.fill: parent; color: Theme.raised; radius: 1 }
                            Rectangle {
                                anchors.bottom: parent.bottom
                                width: parent.width
                                height: Math.max(1, parent.height * (cores.list[parent.index] ?? 0) / 100)
                                radius: 1
                                color: Theme.lively === 0 ? Theme.inkSoft : Theme.hue(1)
                                Behavior on height { NumberAnimation { duration: Theme.ms(400) } }
                            }
                        }
                    }
                }
            }
            Hairline { width: parent.width }

            // ================================================= GPU
            Repeater {
                model: (panel.info.gpus ?? []).length
                Meter {
                    required property int index
                    readonly property var gpu: panel.info.gpus?.[index] ?? ({})
                    width: parent.width
                    title: qsTr("GPU")
                    hue: 2
                    detail: gpu.model || gpu.name || ""
                    value: gpu.asleep ? qsTr("asleep") : gpu.use === null || gpu.use === undefined ? "" : Math.round(gpu.use) + "%"
                    temp: gpu.temp
                    history: panel.gpuHistory[index] ?? []
                    quiet: gpu.asleep ?? false
                    warn: gpu.use >= Config.v["system.warn_use"] || gpu.temp >= Config.v["system.warn_gpu"]
                    note: {
                        const parts = [];
                        if (gpu.asleep)
                            return qsTr("It's switched off to save power, so I'm not waking it up to look.");
                        if (gpu.note)
                            parts.push(gpu.note);
                        if (gpu.memory_total)
                            parts.push(qsTr("%1 of %2 video memory").arg(Format.size(gpu.memory_used)).arg(Format.size(gpu.memory_total)));
                        if (gpu.watts)
                            parts.push(gpu.watts + " W");
                        if (gpu.your_apps_only)
                            parts.push(qsTr("counts your apps only"));
                        if (gpu.shares_cpu_sensor)
                            parts.push(qsTr("shares the CPU's temperature sensor"));
                        return parts.join("  ·  ");
                    }
                }
            }
            Hairline { width: parent.width; visible: (panel.info.gpus ?? []).length > 0 }

            // ================================================= RAM
            Meter {
                width: parent.width
                title: qsTr("RAM")
                hue: 3
                detail: qsTr("%1 of %2").arg(Format.size(panel.info.ram?.used)).arg(Format.size(panel.info.ram?.total))
                value: (panel.info.ram?.use ?? 0) + "%"
                temp: panel.info.ram?.temp
                history: panel.ramHistory
                warn: panel.info.ram?.use >= Config.v["system.warn_use"] || panel.info.ram?.temp >= Config.v["system.warn_ram"]
                note: {
                    const ram = panel.info.ram ?? {};
                    const parts = [];
                    if (ram.swap_total > 0)
                        parts.push(qsTr("%1 of %2 swap").arg(Format.size(ram.swap_used)).arg(Format.size(ram.swap_total)));
                    if (ram.zram > 0)
                        parts.push(qsTr("%1 compressed").arg(Format.size(ram.zram)));
                    return parts.join("  ·  ");
                }
            }
            Hairline { width: parent.width }

            // ================================================= everything else
            Grid {
                width: parent.width
                columns: 2
                columnSpacing: Theme.s4
                rowSpacing: 2
                Repeater {
                    model: {
                        const list = [];
                        const disks = (panel.info.disk ?? []).slice(0, 4);
                        for (const disk of disks)
                            list.push({ name: disk.place, value: qsTr("%1 of %2").arg(Format.size(disk.used, 0)).arg(Format.size(disk.total, 0)) });
                        // Keep the pairs side by side: read next to write, down next to up.
                        const upFor = { name: qsTr("On for"), value: Format.length(panel.info.uptime ?? 0) };
                        const odd = disks.length % 2 === 1;
                        if (odd)
                            list.push(upFor);
                        const activity = panel.info.disk_activity;
                        if (activity)
                            list.push({ name: qsTr("Disk read"), value: Format.speed(activity.read) }, { name: qsTr("Disk write"), value: Format.speed(activity.write) });
                        list.push({ name: qsTr("Download"), value: Format.speed(panel.info.net?.down) }, { name: qsTr("Upload"), value: Format.speed(panel.info.net?.up) });
                        for (const fan of (panel.info.fans ?? []).filter(f => f.rpm > 0).slice(0, 4))
                            list.push({ name: fan.name, value: Math.round(fan.rpm) + " rpm" });
                        if (panel.info.power_watts)
                            list.push({ name: qsTr("Battery drain"), value: panel.info.power_watts + " W" });
                        if (!odd)
                            list.push(upFor);
                        return list;
                    }
                    Item {
                        required property var modelData
                        width: (parent.width - Theme.s4) / 2
                        height: Math.round(22 * Theme.scale)
                        Label { text: parent.modelData.name; soft: true; width: parent.width - number.width - 6; anchors.verticalCenter: parent.verticalCenter }
                        Label { id: number; text: parent.modelData.value; mono: true; font.pixelSize: Theme.textBar; anchors { right: parent.right; verticalCenter: parent.verticalCenter } }
                    }
                }
            }
            // How long programs had to wait. Only worth saying when it's a lot.
            Label {
                readonly property var pressure: panel.info.pressure ?? {}
                visible: text !== ""
                width: parent.width
                wrapMode: Text.WordWrap
                small: true
                color: Theme.warn
                text: pressure.memory > 10 ? qsTr("Programs are waiting for memory. Closing something would help.") : pressure.disk > 30 ? qsTr("Programs are waiting for the disk.") : ""
            }
            Hairline { width: parent.width }

            // ================================================= programs
            Column {
                width: parent.width
                Repeater {
                    model: Math.min(6, (panel.info.top ?? []).length)
                    ProcessRow {
                        required property int index
                        width: parent.width
                        process: panel.info.top?.[index] ?? ({})
                    }
                }
            }
            Item {
                width: parent.width
                height: Theme.control
                Choice {
                    visible: Daemon.powerProfiles
                    label: qsTr("Power profile")
                    options: [{ value: PowerProfile.PowerSaver, label: qsTr("Saver") }, { value: PowerProfile.Balanced, label: qsTr("Balanced") }]
                        .concat(PowerProfiles.hasPerformanceProfile ? [{ value: PowerProfile.Performance, label: qsTr("Fast") }] : [])
                    current: PowerProfiles.profile
                    onPicked: value => PowerProfiles.profile = value
                }
                Btn {
                    anchors.right: parent.right
                    text: qsTr("More details")
                    icon: "terminal"
                    onClicked: {
                        Shell.panel = "";
                        // Use the nicest one that's installed. Everybody has top.
                        Daemon.ask("terminal", { command: ["sh", "-c", "btop 2>/dev/null || htop 2>/dev/null || top"] });
                    }
                }
            }
        }
    }
}
