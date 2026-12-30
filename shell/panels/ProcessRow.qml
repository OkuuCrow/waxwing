// One running program, with buttons to close it.

import QtQuick
import qs.tokens
import qs.parts

Item {
    id: row
    property var process: ({})
    property bool open_: false
    // If the list changes under the pointer, don't close the wrong program.
    property int chosen: 0
    height: Math.round(26 * Theme.scale)
    readonly property bool asking: open_ && chosen === process.pid

    HoverHandler { id: hover }
    Label {
        anchors { left: parent.left; right: numbers.left; rightMargin: Theme.s2; verticalCenter: parent.verticalCenter }
        text: row.process.name ?? ""
    }
    Row {
        id: numbers
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: Theme.s2
        Label { anchors.verticalCenter: parent.verticalCenter; visible: !row.asking; text: Math.round(row.process.cpu ?? 0) + "%"; mono: true; font.pixelSize: Theme.textBar; width: Math.round(44 * Theme.scale); horizontalAlignment: Text.AlignRight }
        Label { anchors.verticalCenter: parent.verticalCenter; visible: !row.asking; text: Format.size(row.process.memory); mono: true; font.pixelSize: Theme.textBar; soft: true; width: Math.round(56 * Theme.scale); horizontalAlignment: Text.AlignRight }
        Btn { anchors.verticalCenter: parent.verticalCenter; visible: row.asking; implicitHeight: 24; text: qsTr("Quit"); onClicked: { Daemon.ask("process.quit", { pid: row.chosen, force: false }); row.open_ = false; } }
        Btn { anchors.verticalCenter: parent.verticalCenter; visible: row.asking; implicitHeight: 24; danger: true; text: qsTr("Force quit"); onClicked: { Daemon.ask("process.quit", { pid: row.chosen, force: true }); row.open_ = false; } }
        IconButton {
            anchors.verticalCenter: parent.verticalCenter
            implicitHeight: 24
            icon: row.asking ? "close" : "more"
            label: qsTr("Close %1").arg(row.process.name ?? "")
            opacity: hover.hovered || activeFocus || row.asking ? 1 : 0
            onClicked: {
                row.open_ = !row.asking;
                row.chosen = row.process.pid ?? 0;
            }
        }
    }
}
