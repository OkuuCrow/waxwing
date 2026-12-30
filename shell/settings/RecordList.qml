// A list of things that have several parts each, like rules or shortcuts.
// You can add, change, remove and reorder them.
//
// fields is a list like [{ key: "run", label: "Command", type: "text" }].

import QtQuick
import Quickshell
import qs.tokens
import qs.parts

Column {
    id: list
    property string setting: ""
    property var fields: []
    property string addText: qsTr("Add")
    property string emptyText: ""
    property var blank: ({})                     // what a new one starts with
    property var titleOf: record => record.name ?? ""
    property var detailOf: record => ""
    // Gives a message if something is wrong with it, or "".
    property var check: record => ""
    // Something extra to show in the editor. It gets the draft.
    property Component extra: null

    readonly property var records: Config.v[setting] ?? []
    // Buttons to put next to the Add button.
    default property alias moreButtons: addRow.data
    property int editing: -1                     // -1 is none, records.length is a new one
    property var draft: ({})
    property string problem: ""

    function start(index, record) {
        problem = "";
        draft = Object.assign({}, blank, record ?? {});
        editing = index;
    }
    function startNew(record) {
        start(records.length, record ?? {});
    }
    // "" and false mean "not set", so leave them out of the file.
    function tidy(record) {
        const clean = {};
        for (const key in record) {
            const value = record[key];
            if (value !== "" && value !== false && value !== undefined && value !== null)
                clean[key] = value;
        }
        return clean;
    }
    function save() {
        const record = tidy(draft);
        problem = check(record);
        if (problem !== "")
            return;
        const copy = Array.from(records);
        copy[editing] = record;
        store(copy);
    }
    function store(records) {
        Daemon.ask("set", { key: setting, value: records }, (answer, error) => {
            list.problem = error ?? "";
            if (!error)
                list.editing = -1;
        });
    }
    function move(index, by) {
        const copy = Array.from(records);
        copy.splice(index + by, 0, copy.splice(index, 1)[0]);
        store(copy);
    }

    Repeater {
        id: repeater
        model: ScriptModel { values: Helpers.count(list.records.length) }
        Column {
            id: slot
            readonly property alias buttons: moveButtons
            required property int index
            readonly property var record: list.records[index] ?? {}
            width: list.width
            ListItem {
                x: -Theme.s2 - 2
                width: parent.width + Theme.s2 * 2 + 2
                title: list.titleOf(slot.record)
                detail: list.detailOf(slot.record)
                Accessible.description: qsTr("Press Enter to change it")
                onClicked: list.editing === slot.index ? list.editing = -1 : list.start(slot.index, slot.record)
                MoveButtons {
                    id: moveButtons
                    rows: repeater
                    place: slot.index
                    name: list.titleOf(slot.record)
                    first: slot.index === 0
                    last: slot.index === list.records.length - 1
                    canMove: list.records.length > 1
                    onMoved: by => list.move(slot.index, by)
                    onRemoved: list.store(list.records.filter((one, i) => i !== slot.index))
                }
            }
            Loader {
                width: parent.width
                active: list.editing === slot.index
                visible: active
                sourceComponent: editor
            }
        }
    }
    Label {
        visible: list.records.length === 0 && list.editing < 0 && list.emptyText !== ""
        width: parent.width
        text: list.emptyText
        soft: true
        wrapMode: Text.WordWrap
        topPadding: Theme.s2
        bottomPadding: Theme.s2
    }
    Loader {
        width: parent.width
        active: list.editing === list.records.length
        visible: active
        sourceComponent: editor
    }
    Row {
        id: addRow
        visible: list.editing < 0
        topPadding: Theme.s2
        spacing: Theme.s2
        Btn {
            text: list.addText
            icon: "plus"
            onClicked: list.startNew()
        }
    }
    Label {
        visible: list.problem !== "" && list.editing < 0
        width: parent.width
        text: list.problem
        color: Theme.hot
        wrapMode: Text.WordWrap
    }

    Component {
        id: editor
        RecordEditor {
            fields: list.fields
            draft: list.draft
            problem: list.problem
            extra: list.extra
            onEdited: draft => {
                list.problem = "";
                list.draft = draft;
            }
            onSaved: list.save()
            onCancelled: list.editing = -1
        }
    }
}
