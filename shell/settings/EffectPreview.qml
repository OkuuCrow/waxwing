// Plays a window effect on a tiny window. It's the same code that niri runs
// for the real ones.

import QtQuick
import Quickshell
import qs.tokens

Item {
    id: preview
    property string value: "pop"
    property bool busy: false
    property bool opening: true
    readonly property bool random: value === "random"
    readonly property real edge: 0.3
    readonly property var names: ["pop", "feather", "wax", "flame", "ripple", "tiles", "curtain", "swirl"]
    property int turn: 0
    onBusyChanged: {
        if (busy)
            play.restart();
        else
            play.stop();
        if (!busy)
            effect.t = 1;
    }

    Image {
        anchors.fill: parent
        source: "file://" + Quickshell.shellPath("../data/wallpapers/snowy-pines.jpg")
        sourceSize: Qt.size(320, 200)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    MiniWindow {
        id: mini
        anchors.centerIn: parent
        width: Math.round(parent.width * 0.56)
        height: Math.round(parent.height * 0.62)
        visible: false
        layer.enabled: true
        layer.smooth: true
    }
    ShaderEffect {
        id: effect
        anchors.centerIn: parent
        width: mini.width * (1 + 2 * preview.edge)
        height: mini.height * (1 + 2 * preview.edge)
        property var source: mini
        property real t: 1
        property real seed: 0.3
        readonly property real opening: preview.opening ? 1 : 0
        readonly property color waxColour: Theme.tip
        readonly property color glowColour: Theme.tail
        // Bigger than it is, so drops and squares get the right size.
        readonly property size size: Qt.size(mini.width * 4.5, mini.height * 4.5)
        readonly property real edge: preview.edge
        fragmentShader: "file://" + Quickshell.shellPath("../assets/shaders/window-" + (preview.random ? preview.names[preview.turn % preview.names.length] : preview.value) + ".qsb")
    }
    Text {
        visible: preview.random && !preview.busy
        anchors.centerIn: parent
        text: "?"
        color: Theme.tip
        font.family: Theme.font
        font.pixelSize: Math.round(parent.height * 0.4)
        font.weight: Font.DemiBold
    }
    SequentialAnimation {
        id: play
        loops: Animation.Infinite
        ScriptAction { script: { effect.seed = Math.random(); preview.turn += 1; } }
        NumberAnimation { target: effect; property: "t"; from: preview.opening ? 0 : 1; to: preview.opening ? 1 : 0; duration: 700 }
        PauseAnimation { duration: 650 }
    }
}
