// Everything that takes something from the screen: pictures, videos, text,
// codes, colours, and a ruler.

import QtQuick
import qs.tokens
import qs.parts

Panel {
    id: panel
    name: "capture"
    panelWidth: Math.round(280 * Theme.scale)

    // Closes first, so the panel isn't in the picture.
    property var next: null
    function run(what) {
        next = what;
        Shell.panel = "";
        soon.restart();
    }
    Timer {
        id: soon
        interval: 280
        onTriggered: panel.next?.()
    }

    readonly property var groups: [
        [
            { icon: "crop", title: qsTr("Screenshot of an area"), run: () => Daemon.ask("screenshot", { what: "area" }) },
            { icon: "window", title: qsTr("Screenshot of the window"), run: () => Daemon.ask("screenshot", { what: "window" }) },
            { icon: "monitor", title: qsTr("Screenshot of the screen"), run: () => Daemon.ask("screenshot", { what: "screen" }) }
        ], [
            { icon: "record", title: qsTr("Record an area"), run: () => Daemon.ask("record.start", { what: "area" }) },
            { icon: "record", title: qsTr("Record the screen"), run: () => Daemon.ask("record.start", { what: "screen" }) },
            { icon: "image", title: qsTr("Record an area as a GIF"), run: () => Daemon.ask("record.start", { what: "area", gif: true }) }
        ], [
            { icon: "text", title: qsTr("Copy text from the screen"), run: () => Daemon.ask("capture.text", {}, Shell.sayCopied) },
            { icon: "qr", title: qsTr("Read a QR code"), run: () => Daemon.ask("capture.code", {}, Shell.sayCopied) },
            { icon: "ruler", title: qsTr("Measure something"), run: () => Shell.ruler = true },
            { icon: "picker", title: qsTr("Pick a colour"), run: () => Daemon.ask("colour.pick") }
        ]
    ]

    Column {
        width: parent.width
        ListItem {
            visible: Daemon.recording !== null
            width: parent.width
            icon: "record"
            tint: Theme.hot
            title: qsTr("Stop recording")
            onClicked: {
                Daemon.ask("record.stop");
                Shell.panel = "";
            }
        }
        Repeater {
            model: panel.groups
            Column {
                id: group
                required property var modelData
                required property int index
                width: parent.width
                Item {
                    visible: group.index > 0
                    width: parent.width
                    height: 9
                    Hairline { width: parent.width; anchors.verticalCenter: parent.verticalCenter }
                }
                Repeater {
                    model: group.modelData
                    ListItem {
                        required property var modelData
                        width: group.width
                        icon: modelData.icon
                        tint: Theme.hue([3, 0, 2][group.index])
                        title: modelData.title
                        onClicked: panel.run(modelData.run)
                    }
                }
            }
        }
        // The last colours. Click one to copy it again.
        Row {
            visible: Daemon.picked.length > 0
            x: Theme.s2
            topPadding: Theme.s2
            spacing: Theme.s1
            Repeater {
                model: Daemon.picked.slice(0, 8)
                Rectangle {
                    id: spot
                    required property string modelData
                    width: Math.round(24 * Theme.scale)
                    height: width
                    radius: Theme.radiusField
                    color: modelData
                    border.width: activeFocus || mouse.containsMouse ? 2 : 1
                    border.color: activeFocus || mouse.containsMouse ? Theme.ink : Theme.line
                    activeFocusOnTab: true
                    Accessible.role: Accessible.Button
                    Accessible.name: qsTr("Copy %1").arg(modelData)
                    Keys.onReturnPressed: copy()
                    function copy() {
                        Daemon.ask("copy", { text: modelData });
                        words.text = qsTr("Copied %1").arg(modelData);
                    }
                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: words.text = spot.modelData
                        onClicked: spot.copy()
                    }
                }
            }
        }
        Label {
            id: words
            visible: Daemon.picked.length > 0
            leftPadding: Theme.s2
            topPadding: Theme.s1
            soft: true
            small: true
            text: qsTr("Colours you picked")
        }
    }
}
