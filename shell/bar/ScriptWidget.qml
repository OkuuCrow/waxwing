// Shows what a program prints. It works with the same scripts Waybar uses:
// each line is either plain text or JSON with text, tooltip and class.
//
// In waxwing.toml:
//     [widgets]
//     script = [{ name = "mail", run = "~/bin/mail.sh", every = 60, click = "thunderbird" }]
// Then add "script:mail" to the bar.

import QtQuick
import Quickshell
import Quickshell.Io
import qs.tokens
import qs.parts

BarButton {
    id: button
    property string which: ""
    readonly property var info: (Config.v["widgets.script"] ?? []).find(w => w.name === which) ?? null
    property string shown: ""
    property string more: ""
    property string kind: ""
    visible: shown !== ""
    tip: more || which
    onClicked: if (info?.click) Quickshell.execDetached(["sh", "-c", info.click])
    onRightClicked: if (info?.right_click) Quickshell.execDetached(["sh", "-c", info.right_click])

    function read(line) {
        if (line.startsWith("{")) {
            try {
                const data = JSON.parse(line);
                shown = String(data.text ?? "");
                more = String(data.tooltip ?? "");
                kind = Array.isArray(data.class) ? data.class.join(" ") : String(data.class ?? "");
                return;
            } catch (problem) {
                // Not JSON after all, so just show it.
            }
        }
        shown = line;
    }
    Process {
        id: program
        command: ["sh", "-c", button.info?.run ?? "true"]
        running: button.info !== null
        stdout: SplitParser { onRead: line => button.read(line) }
    }
    Timer {
        interval: Math.max(1, button.info?.every ?? 60) * 1000
        running: button.info !== null && (button.info.every ?? 60) > 0
        repeat: true
        onTriggered: if (!program.running) program.running = true
    }
    Label {
        text: button.shown
        font.pixelSize: Theme.textBar
        elide: Text.ElideNone
        color: button.kind.includes("critical") || button.kind.includes("urgent") ? Theme.hot : button.kind.includes("warning") ? Theme.warn : Theme.ink
        anchors.verticalCenter: parent.verticalCenter
    }
}
