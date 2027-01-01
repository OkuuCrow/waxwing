// CPU, GPU and RAM on the bar. Click for the system panel.

import QtQuick
import qs.tokens
import qs.parts

BarButton {
    id: button
    panel: "system"
    tip: {
        const top = Daemon.sensors.top ?? [];
        return top.length > 0 ? top.slice(0, 3).map(p => p.name + "  " + Math.round(p.cpu) + "%").join("\n") : qsTr("CPU, GPU and RAM");
    }
    // Asks for the detailed readings while you hover, to show the top programs.
    onHoveredChanged: Daemon.ask("sensors.watch", { on: hovered || Shell.panel === "system" })

    readonly property var data_: Daemon.sensors
    // If there are two GPUs, show the one that's awake and working hardest.
    readonly property var gpu: {
        const awake = (data_.gpus ?? []).filter(g => !g.asleep);
        return awake.sort((a, b) => (b.use ?? 0) - (a.use ?? 0))[0] ?? (data_.gpus ?? [])[0] ?? null;
    }
    readonly property var all: {
        const list = [];
        const limit = Config.v["system.warn_use"] ?? 90;
        for (const what of Config.v["system.show"] ?? []) {
            if (what === "cpu" && data_.cpu?.use !== undefined)
                list.push({ name: "CPU", text: data_.cpu.use + "%", wide: "100%", temp: data_.cpu.temp, percent: data_.cpu.use, high: data_.cpu.use >= limit, hot: data_.cpu.temp >= Config.v["system.warn_cpu"] });
            if (what === "gpu" && gpu)
                list.push({ name: "GPU", text: gpu.asleep ? qsTr("asleep") : gpu.use === null || gpu.use === undefined ? "–" : Math.round(gpu.use) + "%", wide: gpu.asleep ? qsTr("asleep") : "100%", temp: gpu.temp, percent: gpu.use ?? 0, high: gpu.use >= limit, hot: gpu.temp >= Config.v["system.warn_gpu"] });
            if (what === "ram" && data_.ram?.total)
                list.push({ name: "RAM", text: Format.size(data_.ram.used), wide: "88.8G", temp: data_.ram.temp, percent: data_.ram.use, high: data_.ram.use >= limit, hot: data_.ram.temp >= Config.v["system.warn_ram"] });
            if (what === "disk" && data_.disk?.length > 0)
                list.push({ name: qsTr("Disk"), text: Math.round(100 * data_.disk[0].used / data_.disk[0].total) + "%", wide: "100%", percent: 100 * data_.disk[0].used / data_.disk[0].total, high: data_.disk[0].used / data_.disk[0].total >= 0.95 });
            if (what === "net")
                list.push({ name: "↓", text: Format.size(data_.net?.down ?? 0), wide: "888K", percent: 0 }, { name: "↑", text: Format.size(data_.net?.up ?? 0), wide: "888K", percent: 0 });
        }
        return Config.v["system.only_when_high"] ? list.filter(item => item.high || item.hot) : list;
    }
    visible: all.length > 0

    Row {
        spacing: Theme.s3
        height: parent.height
        Repeater {
            // Only the number of items matters here, so the numbers can change
            // without building everything again.
            model: button.all.length
            Reading {
                required property int index
                hue: index + 1
                info: button.all[index] ?? ({})
                height: parent.height
            }
        }
    }
}
