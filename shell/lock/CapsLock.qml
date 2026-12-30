// Finds out if Caps Lock is on. The keyboard's own light is the best way to
// know. Without one, we work it out from the letters you type.

import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: caps
    property bool on: false
    property bool hasLight: false

    function look() {
        light.running = true;
    }
    function key(event) {
        if (event.key === Qt.Key_CapsLock) {
            soon.restart();
            if (!hasLight)
                on = !on;      // a guess, the next letter tells for sure
            return;
        }
        const letter = event.text;
        if (hasLight || letter.length !== 1 || letter.toUpperCase() === letter.toLowerCase())
            return;
        // A big letter without Shift, or a small one with it.
        const shift = (event.modifiers & Qt.ShiftModifier) !== 0;
        on = (letter === letter.toUpperCase()) !== shift;
    }

    Component.onCompleted: look()
    // The light changes a moment after the key.
    Timer {
        id: soon
        interval: 120
        onTriggered: caps.look()
    }
    Process {
        id: light
        command: ["sh", "-c", "cat /sys/class/leds/*::capslock/brightness 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lights = text.trim();
                caps.hasLight = lights !== "";
                if (caps.hasLight)
                    caps.on = lights.split("\n").some(line => line !== "0");
            }
        }
    }
}
