pragma Singleton

// Plays the small sounds, if you turned them on. The files are in
// assets/sounds, and tools/make_sounds.py makes them.

import QtQuick
import Quickshell
import Quickshell.Services.UPower

Singleton {
    readonly property bool on: Config.v["sounds.on"] ?? false

    function play(name) {
        if (!on)
            return;
        const file = Quickshell.shellPath("../assets/sounds/" + name + ".wav");
        const loud = Config.v["sounds.volume"] ?? 0.5;
        // pw-play comes with PipeWire. paplay is for PulseAudio.
        Quickshell.execDetached(["sh", "-c", 'pw-play --volume "$2" "$1" 2>/dev/null || paplay --volume "$3" "$1"', "sh", file, String(loud), String(Math.round(loud * 65536))]);
    }

    // ---- The charger. The first value we hear isn't a change.
    readonly property bool battery: UPower.onBattery
    property bool settled: false
    Timer { interval: 4000; running: true; onTriggered: settled = true }
    onBatteryChanged: if (settled && (Config.v["sounds.power"] ?? true) && UPower.displayDevice?.isLaptopBattery) play(battery ? "plug-out" : "plug-in")
}
