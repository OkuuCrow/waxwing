// The part that opens under a list item so you can change it.

import QtQuick
import qs.tokens
import qs.parts

Item {
    id: editor
    property var fields: []
    property var draft: ({})
    property string problem: ""
    property Component extra: null
    signal edited(var draft)
    signal saved
    signal cancelled

    height: column.height + Theme.s2 * 2
    Component.onCompleted: Qt.callLater(focusFirst)
    onVisibleChanged: if (visible) Qt.callLater(focusFirst)

    // Put the cursor in the first box, so you can start typing.
    function focusFirst() {
        if (!visible)
            return;
        const first = editor.nextItemInFocusChain(true);
        if (first)
            first.forceActiveFocus();
    }
    function change(key, value) {
        const copy = Object.assign({}, draft);
        copy[key] = value;
        edited(copy);
    }

    // A line down the side shows what belongs to this.
    Rectangle {
        y: Theme.s2
        width: 1
        height: parent.height - Theme.s2 * 2
        color: Theme.line
    }
    Column {
        id: column
        x: Theme.s4
        y: Theme.s2
        width: parent.width - x
        Repeater {
            model: editor.fields.length
            Line {
                id: line
                required property int index
                readonly property var info: editor.fields[index] ?? {}
                width: column.width
                title: info.label ?? ""
                help: info.help ?? ""
                Control {
                    info: line.info
                    value: editor.draft[line.info.key]
                    room: line.width
                    onPicked: value => editor.change(line.info.key, value)
                }
            }
        }
        Loader {
            width: parent.width
            sourceComponent: editor.extra
        }
        Label {
            visible: editor.problem !== ""
            width: parent.width
            text: editor.problem
            color: Theme.hot
            wrapMode: Text.WordWrap
            topPadding: Theme.s1
        }
        Row {
            topPadding: Theme.s2
            spacing: Theme.s2
            Btn {
                text: qsTr("Save")
                primary: true
                // Leaving a box saves what's in it, so do that first.
                onClicked: {
                    forceActiveFocus();
                    editor.saved();
                }
            }
            Btn { text: qsTr("Cancel"); flat: true; onClicked: editor.cancelled() }
        }
    }
}
