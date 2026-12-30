// The small display that shows up when you change the volume, microphone,
// brightness or keyboard layout. It never takes clicks or keys.

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Wayland
import qs.tokens
import qs.parts
import qs.session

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
        hide.restart();
    }
    Timer {
        id: hide
        interval: 1200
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
            anchors.bottom: true
            margins.bottom: Theme.s4 * 4
            implicitWidth: row.width + Theme.s4 * 2
            implicitHeight: Theme.control + Theme.s3
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "waxwing-osd"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region {}      // clicks go through it

            Rectangle {
                anchors.fill: parent
                radius: Theme.radiusPanel
                color: Theme.ground
                opacity: osd.shown ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.close } }

                Row {
                    id: row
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
                        height: 4
                        radius: 2
                        color: Theme.line
                        anchors.verticalCenter: parent.verticalCenter
                        readonly property real part: Math.max(0, Math.min(1, osd.value))
                        Rectangle {
                            width: parent.part * parent.width
                            height: parent.height
                            radius: 2
                            color: Theme.inkSoft
                        }
                        Rectangle {
                            visible: !osd.muted
                            x: parent.part * (parent.width - width)
                            anchors.verticalCenter: parent.verticalCenter
                            width: 6
                            height: 14
                            radius: 3
                            color: Theme.tip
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
