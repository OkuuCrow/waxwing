// Shows when the microphone, camera or screen is being used, and by what.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.tokens
import qs.parts

Row {
    id: root
    property string output: ""
    height: parent?.height ?? Theme.barHeight

    // ---- Screen: niri tells us about every screencast.
    readonly property var casts: (Daemon.niri.casts ?? []).filter(cast => cast.is_active)
    // ---- Microphone and camera: look for programs recording in PipeWire.
    readonly property var recording: Pipewire.nodes.values.filter(node => node.isStream && !node.isSink && node.type === PwNodeType.AudioInStream && !(node.properties["stream.monitor"] === "true"))
    readonly property var filming: Pipewire.nodes.values.filter(node => node.properties?.["media.class"] === "Stream/Input/Video" && !(node.name ?? "").includes("niri"))
    PwObjectTracker { objects: root.recording.concat(root.filming) }

    function names(nodes) {
        const list = nodes.map(node => node.properties?.["application.name"] || node.description || node.name || qsTr("An app"));
        return Array.from(new Set(list)).join(", ");
    }

    BarButton {
        visible: root.casts.length > 0
        output: root.output
        tip: qsTr("Your screen is being shared. Click to stop.")
        onClicked: Array.from(new Set(root.casts.map(cast => cast.session_id))).forEach(id => Daemon.niriDo("StopCast", { session_id: id }))
        Row {
            spacing: 5
            height: parent.height
            Icon { name: "screen-share"; color: Theme.tail; anchors.verticalCenter: parent.verticalCenter }
            Label { text: qsTr("Sharing"); color: Theme.tail; font.pixelSize: Theme.textBar; anchors.verticalCenter: parent.verticalCenter }
        }
    }
    BarButton {
        visible: root.recording.length > 0
        output: root.output
        tip: qsTr("%1 is using the microphone. Click to mute it.").arg(root.names(root.recording))
        onClicked: Daemon.ask("volume", { what: "mic-mute" })
        Icon { name: Pipewire.defaultAudioSource?.audio?.muted ? "mic-off" : "mic"; color: Theme.tail; anchors.verticalCenter: parent.verticalCenter }
    }
    BarButton {
        visible: root.filming.length > 0
        output: root.output
        tip: qsTr("%1 is using the camera.").arg(root.names(root.filming))
        Icon { name: "camera"; color: Theme.tail; anchors.verticalCenter: parent.verticalCenter }
    }
}
