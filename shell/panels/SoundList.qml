// Pick which speaker or microphone to use, and set the volume of each app.

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.tokens
import qs.parts

Column {
    id: root
    property bool speakers: true
    readonly property var devices: Pipewire.nodes.values.filter(node => node.audio && !node.isStream && node.isSink === speakers)
    readonly property var current: speakers ? Pipewire.defaultAudioSink : Pipewire.defaultAudioSource
    // Apps that are making sound right now.
    readonly property var apps: speakers ? Pipewire.nodes.values.filter(node => node.audio && node.isStream && node.isSink) : []
    PwObjectTracker { objects: root.visible ? root.apps.concat(root.devices) : [] }

    Repeater {
        model: root.visible ? root.devices : []
        ListItem {
            required property var modelData
            width: root.width
            icon: modelData.name.includes("bluez") ? "headphones" : root.speakers ? "speaker" : "mic"
            title: modelData.nickname || modelData.description || modelData.name
            marked: modelData === root.current
            onClicked: {
                if (root.speakers)
                    Pipewire.preferredDefaultAudioSink = modelData;
                else
                    Pipewire.preferredDefaultAudioSource = modelData;
            }
        }
    }
    Repeater {
        model: root.visible ? root.apps : []
        SoundSlider {
            required property var modelData
            width: root.width
            node: modelData
            canOpen: false
            label: modelData.properties["application.name"] ?? modelData.description ?? ""
            image: Quickshell.iconPath(modelData.properties["application.icon-name"] ?? (modelData.properties["application.process.binary"] ?? ""), "application-x-executable")
        }
    }
}
