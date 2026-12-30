// Single design numbers from tokens/Theme.qml that you can replace.

import QtQuick
import qs.tokens
import qs.parts

Column {
    id: lines
    readonly property var changes: Config.v["tokens"] ?? {}
    // "normal" is what the box shows while it's empty.
    readonly property var known: [
        { id: "radius_panel", normal: 10, name: qsTr("Panel corners"), most: 40 }, { id: "radius_button", normal: 6, name: qsTr("Button corners"), most: 30 },
        { id: "radius_field", normal: 4, name: qsTr("Text box corners"), most: 30 }, { id: "text_body", normal: 13, name: qsTr("Text"), least: 8, most: 32 },
        { id: "bar_text", normal: 12, name: qsTr("Text on the bar"), least: 8, most: 32 }, { id: "text_small", normal: 11, name: qsTr("Small text"), least: 7, most: 28 },
        { id: "text_heading", normal: 18, name: qsTr("Headings"), least: 10, most: 48 }, { id: "control", normal: 30, name: qsTr("Button height"), least: 20, most: 80 },
        { id: "open_ms", normal: 160, name: qsTr("Panels open in"), help: qsTr("Milliseconds."), most: 1000 }, { id: "close_ms", normal: 110, name: qsTr("Panels close in"), help: qsTr("Milliseconds."), most: 1000 }
    ]
    // An empty value takes the number out again.
    function save(id, value) {
        const copy = Object.assign({}, changes);
        if (value === undefined)
            delete copy[id];
        else
            copy[id] = value;
        Daemon.set("tokens", copy);
    }

    Repeater {
        model: lines.known
        Line {
            id: line
            required property var modelData
            width: lines.width
            title: modelData.name
            help: modelData.help ?? ""
            changed: lines.changes[modelData.id] !== undefined
            onReset: lines.save(modelData.id, undefined)
            Field {
                id: box
                width: Math.round(64 * Theme.scale)
                mono: true
                hint: line.modelData.normal
                label: line.title
                text: lines.changes[line.modelData.id] ?? ""
                function save() {
                    const number = Math.round(parseFloat(text));
                    const old = lines.changes[line.modelData.id];
                    line.problem = "";
                    if (text.trim() === "") {
                        if (old !== undefined)
                            lines.save(line.modelData.id, undefined);
                    } else if (isNaN(number) || number < (line.modelData.least ?? 0) || number > line.modelData.most) {
                        line.problem = qsTr("Write a number from %1 to %2.").arg(line.modelData.least ?? 0).arg(line.modelData.most);
                    } else if (number !== old) {
                        lines.save(line.modelData.id, number);
                    }
                }
                Connections {
                    target: box.input
                    function onEditingFinished() { box.save(); }
                }
            }
        }
    }
}
