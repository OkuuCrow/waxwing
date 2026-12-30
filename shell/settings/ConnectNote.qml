// Says exactly what Connect is going to change, before it does it.

import QtQuick
import qs.tokens
import qs.parts

Item {
    id: note
    property var steps: []             // [{ file, line }]
    signal accepted
    signal cancelled
    height: column.height + Theme.s3
    Component.onCompleted: Qt.callLater(() => yes.forceActiveFocus())

    // Every file once, even if two lines go in it.
    readonly property var files: steps.map(step => step.file).filter((file, i, all) => all.indexOf(file) === i)

    Rectangle {
        width: 1
        height: column.height
        color: Theme.line
    }
    Column {
        id: column
        x: Theme.s4
        width: parent.width - x
        spacing: Theme.s2
        Repeater {
            model: note.files
            Column {
                id: file
                required property string modelData
                readonly property var lines: note.steps.filter(step => step.file === modelData)
                width: column.width
                spacing: 2
                Label {
                    width: parent.width
                    text: (file.lines.length === 1 ? qsTr("This puts one line in %1:") : qsTr("This puts these lines in %1:")).arg(file.modelData)
                    wrapMode: Text.WordWrap
                }
                Label {
                    width: parent.width
                    text: file.lines.map(step => step.line.replace("$HOME", Helpers.home)).join("\n")
                    mono: true
                    wrapMode: Text.WrapAnywhere
                }
            }
        }
        Label {
            width: parent.width
            text: qsTr("Nothing else in there changes. The old file is copied first, with a name that ends in .before-waxwing.")
            soft: true
            wrapMode: Text.WordWrap
        }
        Row {
            spacing: Theme.s2
            Btn { id: yes; text: note.steps.length === 1 ? qsTr("Add the line") : qsTr("Add the lines"); primary: true; onClicked: note.accepted() }
            Btn { text: qsTr("Not now"); flat: true; onClicked: note.cancelled() }
        }
    }
}
