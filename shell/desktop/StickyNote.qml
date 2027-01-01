// The top of your notes. Click it to write.

import QtQuick
import Quickshell
import Quickshell.Io
import qs.tokens
import qs.parts

Card {
    FileView {
        id: file
        path: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/waxwing/notes.md"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }
    // The first note makes the file, and you can't watch a file that isn't
    // there yet. So look again when the notes close.
    Connections {
        target: Shell
        function onPanelChanged() { later.restart(); }
    }
    Timer { id: later; interval: 500; onTriggered: file.reload() }
    Label {
        width: parent.width
        text: file.text().trim() || qsTr("Click to write something.")
        soft: file.text().trim() === ""
        wrapMode: Text.Wrap
        maximumLineCount: 12
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Shell.openPanel("notes") }
    }
}
