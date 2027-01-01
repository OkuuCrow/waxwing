// Shows how one wallpaper turns into another.

import QtQuick
import Quickshell
import qs.tokens

Item {
    id: preview
    property string value: "fade"
    property bool busy: false
    property int turn: 0
    readonly property var names: ["fade", "wax", "circle", "wave", "wipe", "blinds", "tiles"]
    onBusyChanged: {
        if (busy) {
            play.restart();
        } else {
            play.stop();
            effect.t = value === "none" ? 0 : 0.45;
        }
    }
    component Small: Image {
        anchors.fill: parent
        visible: false
        layer.enabled: true
        sourceSize: Qt.size(320, 200)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    Small { id: one; source: "file://" + Quickshell.shellPath("../data/wallpapers/snowy-pines.jpg") }
    Small { id: two; source: "file://" + Quickshell.shellPath("../data/wallpapers/autumn-path.jpg") }
    ShaderEffect {
        id: effect
        anchors.fill: parent
        property var before: one
        property var after: two
        property real t: preview.value === "none" ? 0 : 0.45
        property real seed: 0.4
        readonly property real kind: preview.value === "random" ? 1 + preview.turn % 6 : Math.max(0, preview.names.indexOf(preview.value))
        readonly property color waxColour: Theme.tip
        readonly property size size: Qt.size(width * 5, height * 5)
        readonly property point start: Qt.point(0.4, 0.45)
        fragmentShader: "file://" + Quickshell.shellPath("../assets/shaders/change.qsb")
    }
    SequentialAnimation {
        id: play
        loops: Animation.Infinite
        ScriptAction { script: { effect.seed = Math.random(); preview.turn += 1; } }
        NumberAnimation { target: effect; property: "t"; from: 0; to: 1; duration: preview.value === "none" ? 1 : 950; easing.type: Easing.InOutQuad }
        PauseAnimation { duration: 700 }
    }
}
