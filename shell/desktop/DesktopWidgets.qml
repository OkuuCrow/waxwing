// Things that sit on the wallpaper, under your windows. There are none until
// you add one. "Change the desktop widgets" in the launcher lets you move them.
//
// Each one is saved as { kind, monitor, x, y }. x and y go from 0 to 1, so
// they stay in the same spot when the screen size changes.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.tokens
import qs.parts

Variants {
    id: root
    readonly property var all: Config.v["desktop.widgets"] ?? []
    readonly property bool editing: Shell.editingDesktop
    model: all.length > 0 || editing ? Quickshell.screens : []

    function save(list) {
        Daemon.set("desktop.widgets", list);
    }

    PanelWindow {
        id: window
        required property var modelData
        screen: modelData
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: 0
        WlrLayershell.namespace: "waxwing-desktop"
        // While you move them they come to the front.
        WlrLayershell.layer: root.editing ? WlrLayer.Top : WlrLayer.Bottom
        WlrLayershell.keyboardFocus: root.editing ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        Rectangle {
            anchors.fill: parent
            visible: root.editing
            color: Qt.rgba(0, 0, 0, 0.3)
            focus: root.editing
            Keys.onEscapePressed: Shell.editingDesktop = false
        }

        Repeater {
            model: root.all
            Item {
                id: slot
                required property var modelData
                required property int index
                visible: !modelData.monitor || modelData.monitor === window.modelData.name
                width: thing.width
                height: thing.height
                x: Math.round((window.width - width) * (modelData.x ?? 0.5))
                y: Math.round((window.height - height) * (modelData.y ?? 0.3))

                Loader {
                    id: thing
                    source: ({ clock: "BigClock.qml", agenda: "Agenda.qml", note: "StickyNote.qml", system: "SmallReadings.qml", todo: "TodoCard.qml", weather: "WeatherCard.qml", music: "MusicCard.qml", bird: "BirdCard.qml" })[slot.modelData.kind] ?? ""
                }
                Rectangle {
                    visible: root.editing
                    anchors.fill: parent
                    anchors.margins: -6
                    color: "transparent"
                    radius: Theme.radiusButton
                    border.width: 1
                    border.color: Theme.ink
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.SizeAllCursor
                        drag.target: slot
                        drag { minimumX: 0; minimumY: 0; maximumX: window.width - slot.width; maximumY: window.height - slot.height }
                        onReleased: {
                            const list = root.all.map(one => Object.assign({}, one));
                            list[slot.index].x = Math.round(slot.x / Math.max(1, window.width - slot.width) * 1000) / 1000;
                            list[slot.index].y = Math.round(slot.y / Math.max(1, window.height - slot.height) * 1000) / 1000;
                            list[slot.index].monitor = window.modelData.name;
                            root.save(list);
                        }
                    }
                    IconButton {
                        // Half outside, so it doesn't cover what's in the corner.
                        anchors { right: parent.right; top: parent.top; rightMargin: -width / 2; topMargin: -height / 2 }
                        flat: false
                        icon: "close"
                        label: qsTr("Remove")
                        onClicked: root.save(root.all.filter((one, i) => i !== slot.index))
                    }
                }
            }
        }

        // ---- What you can add
        Rectangle {
            visible: root.editing
            anchors { bottom: parent.bottom; bottomMargin: Theme.s4 * 2; horizontalCenter: parent.horizontalCenter }
            width: choices.width + Theme.s3 * 2
            height: Theme.control + Theme.s3 * 2
            radius: Theme.radiusPanel
            color: Theme.ground
            Row {
                id: choices
                anchors.centerIn: parent
                spacing: Theme.s1
                Repeater {
                    model: [
                        { kind: "clock", icon: "clock", name: qsTr("Clock") },
                        { kind: "agenda", icon: "calendar", name: qsTr("Next events") },
                        { kind: "note", icon: "note", name: qsTr("Note") },
                        { kind: "system", icon: "cpu", name: qsTr("CPU and RAM") },
                        { kind: "todo", icon: "todo", name: qsTr("To-do") },
                        { kind: "weather", icon: "sun-cloud", name: qsTr("Weather") },
                        { kind: "music", icon: "bars", name: qsTr("Dancing bars") },
                        { kind: "bird", icon: "bird", name: qsTr("The bird") }
                    ]
                    Btn {
                        required property var modelData
                        flat: true
                        icon: modelData.icon
                        text: modelData.name
                        onClicked: root.save(root.all.concat([{ kind: modelData.kind, monitor: window.modelData.name, x: 0.5, y: 0.35 }]))
                    }
                }
                Btn { primary: true; text: qsTr("Done"); onClicked: Shell.editingDesktop = false }
            }
        }
    }
}
