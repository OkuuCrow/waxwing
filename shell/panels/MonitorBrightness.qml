// Brightness for normal monitors, using ddcutil. It talks to the monitor
// over the video cable, which is slow, so only ask when the panel opens.

import QtQuick
import Quickshell.Io
import qs.tokens
import qs.parts

Column {
    id: root
    property bool showing: false
    property var monitors: []      // [{ bus, name, value }]
    property string problem: ""
    onShowingChanged: if (showing && monitors.length === 0) detect.running = true
    Component.onCompleted: if (showing) detect.running = true

    Process {
        id: detect
        command: ["sh", "-c", "command -v ddcutil >/dev/null || exit 3; ddcutil detect --brief 2>&1"]
        stdout: StdioCollector {
            onStreamFinished: {
                // Each monitor has a line with its bus and a line with its name.
                const found = [];
                for (const block of text.split(/\n\s*\n/)) {
                    const bus = block.match(/\/dev\/i2c-(\d+)/)?.[1];
                    const name = block.match(/Monitor:\s*(.*)/)?.[1]?.split(":")[1];
                    if (bus && /^Display/m.test(block))
                        found.push({ bus: bus, name: name || qsTr("Monitor") });
                }
                root.monitors = found;
                root.problem = /permission|EACCES/i.test(text) ? qsTr("To change your monitor's brightness, your user needs to be in the i2c group. Run waxwing doctor for the command.") : "";
            }
        }
    }
    Repeater {
        model: root.monitors
        Item {
            id: row
            required property var modelData
            property real value: 0.5
            width: root.width
            height: Theme.control
            Process {
                running: true
                command: ["ddcutil", "--bus", row.modelData.bus, "getvcp", "10", "--brief"]
                stdout: StdioCollector {
                    // "VCP 10 C 60 100" is now and the most it can be.
                    onStreamFinished: {
                        const parts = text.trim().split(/\s+/);
                        row.value = Number(parts[3]) / Math.max(1, Number(parts[4])) || 0.5;
                    }
                }
            }
            Process { id: change }
            Icon { id: sun; x: Theme.s2 + 2; name: "monitor"; color: Theme.inkSoft; anchors.verticalCenter: parent.verticalCenter }
            Label { id: name; anchors { left: sun.right; leftMargin: Theme.s3; verticalCenter: parent.verticalCenter } width: Math.round(84 * Theme.scale); text: row.modelData.name; small: true; soft: true }
            Slider {
                anchors { left: name.right; leftMargin: Theme.s2; right: parent.right; rightMargin: Theme.control + 4; verticalCenter: parent.verticalCenter }
                label: qsTr("Brightness of %1").arg(row.modelData.name)
                value: row.value
                // Only at the end of a drag, because each change takes a while.
                onReleased: value => {
                    row.value = value;
                    change.exec(["ddcutil", "--bus", row.modelData.bus, "setvcp", "10", String(Math.round(value * 100))]);
                }
            }
        }
    }
    Label {
        visible: root.problem !== ""
        width: parent.width
        leftPadding: Theme.s2
        wrapMode: Text.WordWrap
        soft: true
        small: true
        text: root.problem
    }
}
