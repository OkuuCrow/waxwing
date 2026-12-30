// A colour: a swatch, its code, and a button to pick one from the screen.

import QtQuick
import qs.tokens
import qs.parts

Column {
    id: control
    property string value: "#808080"
    property string label: ""
    property string problem: ""
    signal picked(string value)
    spacing: Theme.s1

    function choose(text) {
        text = text.trim().toLowerCase();
        if (!text.startsWith("#"))
            text = "#" + text;
        // #abc is short for #aabbcc.
        if (/^#[0-9a-f]{3}$/.test(text))
            text = "#" + text[1] + text[1] + text[2] + text[2] + text[3] + text[3];
        if (!/^#[0-9a-f]{6}$/.test(text)) {
            problem = qsTr("Write the colour like #c8515f.");
            return;
        }
        problem = "";
        box.text = text;
        if (text !== value)
            picked(text);
    }
    onValueChanged: box.text = value

    Row {
        spacing: Theme.s2
        Rectangle {
            width: Theme.control
            height: Theme.control
            radius: Theme.radiusField
            color: control.value
        }
        Field {
            id: box
            width: Math.round(96 * Theme.scale)
            mono: true
            text: control.value
            label: control.label
            onAccepted: text => control.choose(text)
        }
        Btn {
            text: qsTr("Pick from the screen")
            icon: "picker"
            onClicked: Daemon.ask("colour.pick", {}, (hex, error) => {
                control.problem = error ?? "";
                if (hex)
                    control.choose(hex);
            })
        }
    }
    Label {
        visible: control.problem !== ""
        text: control.problem
        color: Theme.hot
        small: true
    }
}
