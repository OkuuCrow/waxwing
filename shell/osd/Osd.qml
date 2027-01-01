// The small display that shows up when you change the volume, microphone,
// brightness or keyboard layout. It never takes clicks or keys.

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Wayland
import qs.tokens
import qs.parts
import qs.session
import qs.bar

Scope {
    id: osd

    property string kind: ""      // "volume", "mic", "brightness" or "layout"
    property bool shown: false

    readonly property var speaker: Pipewire.defaultAudioSink
    readonly property var mic: Pipewire.defaultAudioSource
    // Without this Quickshell doesn't know their volume.
    PwObjectTracker {
        objects: [osd.speaker, osd.mic].filter(node => node)
    }

    readonly property var sound: kind === "volume" ? speaker?.audio : kind === "mic" ? mic?.audio : null
    readonly property bool muted: sound?.muted ?? false
    readonly property real value: kind === "brightness" ? Daemon.brightness?.value ?? 0 : sound?.volume ?? 0
    readonly property string icon: {
        if (kind === "layout")
            return "keyboard";
        if (kind === "brightness")
            return "brightness";
        if (kind === "mic")
            return muted ? "mic-off" : "mic";
        return muted ? "volume-off" : value < 0.35 ? "volume-low" : "volume";
    }

    function show(what) {
        // Nothing to show without a sound card or a built-in screen.
        if (what === "volume" && !speaker?.audio || what === "mic" && !mic?.audio || what === "brightness" && !Daemon.brightness)
            return;
        kind = what;
        shown = true;
        if (what === "volume" && Config.v["sounds.volume_keys"])
            Sounds.play("tick");
        hide.restart();
    }
    Timer {
        id: hide
        interval: Config.v["osd.ms"] ?? 1200
        onTriggered: osd.shown = false
    }

    Connections {
        target: Daemon
        function onShellAction(action, args) {
            if (action === "osd")
                osd.show(args[0]);
        }
    }

    // ---- Keyboard layout. The first one we hear about isn't a change.
    readonly property var layouts: Daemon.niri.layouts?.names ?? []
    readonly property string layout: layouts[Daemon.niri.layouts?.current_idx ?? 0] ?? ""
    property string lastLayout: ""
    onLayoutChanged: {
        if (lastLayout !== "" && layout !== "" && layouts.length > 1)
            show("layout");
        lastLayout = layout;
    }

    WhileOpen {
        wanted: osd.shown
        PanelWindow {
            id: window
            screen: Quickshell.screens.find(s => s.name === Shell.focusedScreen()) ?? Quickshell.screens[0]
            readonly property string place: Config.v["osd.place"] ?? "bottom"
            // The layout only has a name, so it's always a line of text.
            readonly property string style: osd.kind === "layout" ? "line" : Config.v["osd.style"] ?? "candle"
            anchors { top: window.place === "top"; bottom: window.place === "bottom"; left: window.place === "left"; right: window.place === "right" }
            margins { top: Theme.barHeight + Theme.s4 * 2; bottom: Theme.s4 * 3; left: Theme.s4 * 2; right: Theme.s4 * 2 }
            implicitWidth: plate.width + 40
            implicitHeight: plate.height + 40
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "waxwing-osd"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region {}      // clicks go through it

            Rectangle {
                id: plate
                anchors.centerIn: parent
                width: window.style === "candle" ? 96 : window.style === "number" ? big.width + Theme.s4 * 3 : row.width + Theme.s4 * 2
                height: window.style === "candle" ? tall.height + Theme.s3 * 2 : window.style === "number" ? big.height + Theme.s3 * 2 : Theme.control + Theme.s3
                radius: Math.min(height / 2, Theme.radiusPanel + 4)
                color: Theme.plate
                border.width: Config.v["look.outline"] ? 1 : 0
                border.color: Theme.line
                // Pops up, and shrinks away.
                property bool here: false
                Component.onCompleted: here = true
                readonly property bool up: here && osd.shown
                opacity: up ? 1 : 0
                scale: up || Theme.still ? 1 : 0.7
                Behavior on opacity { NumberAnimation { duration: Theme.close } }
                Behavior on scale { NumberAnimation { duration: osd.shown ? Theme.open : Theme.close; easing.type: osd.shown ? Theme.curve : Easing.InCubic; easing.overshoot: 2 } }

                // ---- A candle
                Column {
                    id: tall
                    visible: window.style === "candle"
                    anchors.centerIn: parent
                    spacing: Theme.s2
                    Candlestick {
                        anchors.horizontalCenter: parent.horizontalCenter
                        value: osd.value
                        muted: osd.muted
                        light: osd.kind === "brightness"
                    }
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: Theme.s1 + 1
                        Icon { name: osd.icon; size: 13; color: Theme.inkSoft; anchors.verticalCenter: parent.verticalCenter }
                        Label { text: osd.muted ? qsTr("Muted") : Math.round(osd.value * 100) + "%"; small: true; bold: true }
                    }
                }
                // ---- A big number
                Column {
                    id: big
                    visible: window.style === "number"
                    anchors.centerIn: parent
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: Theme.s2
                        Icon { name: osd.icon; size: 26; color: osd.muted ? Theme.inkSoft : Theme.tip; anchors.verticalCenter: parent.verticalCenter }
                        RollingText { height: 48; size: 40; text: osd.muted ? "0" : String(Math.round(osd.value * 100)) }
                    }
                }

                Row {
                    id: row
                    visible: window.style === "line"
                    anchors.centerIn: parent
                    height: parent.height
                    spacing: Theme.s3
                    Icon {
                        name: osd.icon
                        color: osd.muted ? Theme.inkSoft : Theme.ink
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    // The same line and tip as our sliders.
                    Rectangle {
                        visible: osd.kind !== "layout"
                        width: 180
                        height: 8
                        radius: 4
                        color: Theme.line
                        anchors.verticalCenter: parent.verticalCenter
                        readonly property real part: Math.max(0, Math.min(1, osd.value))
                        Rectangle {
                            width: parent.part * parent.width
                            height: parent.height
                            radius: 4
                            color: osd.muted || Theme.lively === 0 ? Theme.inkSoft : Theme.tip
                            Behavior on width { NumberAnimation { duration: Theme.quick } }
                        }
                        Rectangle {
                            visible: !osd.muted
                            x: parent.part * (parent.width - width)
                            anchors.verticalCenter: parent.verticalCenter
                            width: 6
                            height: 18
                            radius: 3
                            color: Theme.lively === 0 ? Theme.tip : Theme.ink
                        }
                    }
                    Label {
                        text: osd.kind === "layout" ? osd.layout : osd.muted ? qsTr("Muted") : Math.round(osd.value * 100) + "%"
                        mono: osd.kind !== "layout"
                        // The same width for "5%" and "100%", so nothing jumps.
                        width: osd.kind === "layout" ? implicitWidth : widest.width
                        horizontalAlignment: Text.AlignRight
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    TextMetrics {
                        id: widest
                        font.family: Theme.mono
                        font.pixelSize: Theme.textBody
                        text: qsTr("Muted") + " "
                    }
                }
            }
        }
    }
}
