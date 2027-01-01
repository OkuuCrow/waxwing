// "Look at something far away." Covers the screen softly for a few seconds.
// It waits while something is fullscreen or shared, so it never shows up in
// the middle of a game or a call.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.tokens
import qs.parts
import qs.bar

Scope {
    id: root
    property var waiting: null          // { kind, seconds, asked } until it can start
    property var now: null              // the one that's on the screen
    property real left: 0
    readonly property bool busy: Shell.fullscreen || Shell.sharing || Daemon.gameMode || Daemon.locked || Daemon.recording !== null
    readonly property bool canSkip: (Config.v["breaks.skip"] ?? true) || (now?.asked ?? false)
    readonly property bool standing: now?.kind === "stand"

    Connections {
        target: Daemon
        function onHappened(name, data) {
            if (name === "break")
                root.waiting = data;
        }
    }
    onWaitingChanged: start()
    onBusyChanged: start()
    function start() {
        if (!waiting || now || (busy && !waiting.asked))
            return;
        now = waiting;
        waiting = null;
        left = now.seconds;
        Shell.closeAll();
        Sounds.play("chirp");
    }
    function finish() {
        if (now)
            Daemon.ask("break.done", { kind: now.kind });
        now = null;
    }
    function later() {
        Daemon.ask("break.later", { seconds: 180 });
        now = null;
    }
    Timer {
        interval: 100
        repeat: true
        running: root.now !== null
        onTriggered: {
            root.left -= 0.1;
            if (root.left <= 0) {
                Sounds.play("bell");
                root.finish();
            }
        }
    }

    Variants {
        model: root.now !== null || fade.running ? Quickshell.screens : []
        PanelWindow {
            id: window
            required property var modelData
            readonly property bool main: modelData.name === Shell.focusedScreen()
            screen: modelData
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "waxwing-break"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: main && root.now ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            Rectangle {
                anchors.fill: parent
                color: Theme.ground
                opacity: root.now ? 0.93 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.ms(700) } }
            }
            MouseArea { anchors.fill: parent }
            Column {
                visible: window.main && root.now !== null
                anchors.centerIn: parent
                spacing: Theme.s3
                focus: true
                Keys.onEscapePressed: if (root.canSkip) root.finish()
                Waxwing {
                    anchors.horizontalCenter: parent.horizontalCenter
                    size: Math.round(230 * Theme.scale)
                    // It looks away too.
                    transform: Scale { origin.x: 115 * Theme.scale; xScale: root.standing ? 1 : -1 }
                }
                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    font.pixelSize: Math.round(34 * Theme.scale)
                    text: root.standing ? qsTr("Stand up for a bit") : qsTr("Look at something far away")
                }
                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    soft: true
                    text: root.standing ? qsTr("Walk around, or get some water.") : qsTr("Out of a window is best.")
                }
                // The time that's left, as a line that melts away
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.round(320 * Theme.scale)
                    height: 10
                    radius: 5
                    color: Theme.raised
                    Rectangle {
                        width: Math.max(height, parent.width * Math.max(0, root.left) / Math.max(1, root.now?.seconds ?? 1))
                        height: parent.height
                        radius: 5
                        color: Theme.tip
                    }
                    FlameShape {
                        visible: Theme.flames
                        x: parent.width * Math.max(0, root.left) / Math.max(1, root.now?.seconds ?? 1) - width / 2
                        anchors.bottom: parent.verticalCenter
                        width: 16
                        height: 25
                        color: Theme.tail
                    }
                }
                Row {
                    visible: root.canSkip
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: Theme.s2
                    Btn { text: qsTr("In 3 minutes"); visible: !(root.now?.asked ?? false); onClicked: root.later() }
                    Btn { flat: true; text: qsTr("Skip"); onClicked: root.finish() }
                }
            }
        }
    }
    // Keeps the windows a moment longer so they can fade away.
    Timer { id: fade; interval: Theme.ms(750); running: false }
    onNowChanged: if (!now) fade.restart()
}
