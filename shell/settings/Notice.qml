// Problems the daemon found in waxwing.toml, and errors that came up while
// this window is open.

import QtQuick
import qs.tokens
import qs.parts

Column {
    id: notice
    readonly property var problems: Daemon.configInfo.problems ?? []
    property string error: ""
    bottomPadding: problems.length > 0 || error !== "" ? Theme.s2 : 0
    spacing: Theme.s1

    Connections {
        target: Daemon
        function onHappened(name, data) {
            if (name === "error")
                notice.error = data.text;
        }
    }
    Repeater {
        model: notice.error !== "" ? notice.problems.concat([notice.error]) : notice.problems
        Row {
            required property string modelData
            width: notice.width
            spacing: Theme.s2
            Icon {
                id: mark
                name: "warning"
                color: Theme.warn
                y: Math.round((words.font.pixelSize * 1.3 - height) / 2)
            }
            Label {
                id: words
                width: parent.width - mark.width - Theme.s2
                text: modelData
                wrapMode: Text.WordWrap
            }
        }
    }
    Row {
        visible: notice.problems.length > 0 || notice.error !== ""
        x: Theme.icon + Theme.s2
        spacing: Theme.s2
        TextButton {
            visible: notice.problems.length > 0
            text: qsTr("Open the file")
            onClicked: Daemon.ask("open", { path: Helpers.config + "/waxwing.toml" })
        }
        TextButton {
            visible: notice.error !== ""
            text: qsTr("Hide")
            onClicked: notice.error = ""
        }
    }
}
