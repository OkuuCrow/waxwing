// A box for one piece of text. It saves on Enter or when you leave it.
// If info.known has a list of names, matching ones show up under the box.

import QtQuick
import qs.tokens
import qs.parts

Column {
    id: control
    property var info: ({})
    property string value: ""
    signal picked(string value)
    spacing: 2

    readonly property var known: info.known ?? knownFor(info.key ?? "")
    readonly property bool typing: box.input.activeFocus && box.text !== value
    readonly property var matches: {
        const text = box.text.toLowerCase();
        if (!typing || text === "")
            return [];
        return known.filter(name => name.toLowerCase().includes(text) && name !== box.text).slice(0, 5);
    }

    function knownFor(key) {
        return key === "look.font" || key === "look.mono_font" ? Qt.fontFamilies() : [];
    }
    function save() {
        if (box.text !== value)
            picked(box.text);
    }
    onValueChanged: if (box.text !== value) box.text = value

    Field {
        id: box
        width: parent.width
        text: control.value
        hint: control.info.hint ?? ""
        label: control.info.label ?? ""
        mono: control.info.mono ?? false
        onAccepted: control.save()
        Connections {
            target: box.input
            function onActiveFocusChanged() {
                if (!box.input.activeFocus)
                    control.save();
            }
        }
    }
    Repeater {
        model: control.matches
        ListItem {
            required property string modelData
            width: control.width
            title: modelData
            activeFocusOnTab: false
            // onPressed would come too late, the box saves when it loses focus.
            onClicked: {
                box.text = modelData;
                control.save();
            }
        }
    }
}
