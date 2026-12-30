// A list you can change: add, remove, edit, and move things up or down.

import QtQuick
import Quickshell
import qs.tokens
import qs.parts

Column {
    id: control
    property var info: ({})
    property var value: []
    signal picked(var value)
    spacing: 2

    // Runs a change on a copy, then saves it.
    function change(edit) {
        const copy = Array.from(value);
        edit(copy);
        picked(copy);
    }
    function add() {
        const text = box.text.trim();
        if (text === "" || value.includes(text))
            return;
        box.text = "";
        change(list => list.push(text));
    }

    Repeater {
        id: repeater
        model: ScriptModel { values: Helpers.count(control.value.length) }
        Row {
            id: item
            readonly property alias buttons: moveButtons
            required property int index
            readonly property string text: control.value[index] ?? ""
            spacing: 2
            Field {
                id: name
                width: control.width - moveButtons.width - item.spacing
                text: item.text
                label: qsTr("%1, number %2").arg(control.info.label ?? "").arg(item.index + 1)
                Connections {
                    target: name.input
                    function onEditingFinished() {
                        const text = name.text.trim();
                        if (text === "")
                            name.text = item.text;
                        else if (text !== item.text)
                            control.change(list => list[item.index] = text);
                    }
                }
            }
            MoveButtons {
                id: moveButtons
                rows: repeater
                place: item.index
                name: item.text
                first: item.index === 0
                last: item.index === control.value.length - 1
                onMoved: by => control.change(list => list.splice(item.index + by, 0, list.splice(item.index, 1)[0]))
                onRemoved: control.change(list => list.splice(item.index, 1))
            }
        }
    }
    Row {
        spacing: 2
        Field {
            id: box
            width: control.width - addButton.width - parent.spacing
            hint: control.value.length === 0 ? qsTr("Nothing here yet. Type one and press Enter.") : qsTr("Add another")
            label: qsTr("Add to %1").arg(control.info.label ?? "")
            onAccepted: control.add()
        }
        IconButton {
            id: addButton
            icon: "plus"
            label: qsTr("Add")
            enabled: box.text.trim() !== ""
            onClicked: control.add()
        }
    }
}
