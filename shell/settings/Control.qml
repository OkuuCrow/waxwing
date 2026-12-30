// Picks the control that fits a kind of setting: a switch, a slider, a box
// to type in, and so on. "picked" fires when the value should change.
//
// info is { type, label, min, max, step, options, hint, mono, normal }.

import QtQuick
import qs.tokens
import qs.parts

Loader {
    id: control
    property var info: ({ type: "text" })
    property var value
    property int room: 400             // the most space it can take
    signal picked(var value)

    // Commands are long, so they get more room.
    readonly property int boxWidth: Math.min(room, Math.round((info.mono || info.type === "keys" ? 340 : 240) * Theme.scale))

    sourceComponent: {
        switch (info.type) {
        case "bool": return toggle;
        case "int":
        case "float": return number;
        case "choice": return choice;
        case "list": return list;
        case "color": return color;
        case "palette": return palettes;
        case "keys": return keys;
        case "text": return text;
        }
        return null;
    }

    Component {
        id: toggle
        Toggle {
            on: control.value === true
            label: control.info.label ?? ""
            onToggled: on => control.picked(on)
        }
    }
    Component {
        id: number
        NumberControl {
            info: control.info
            value: control.value ?? control.info.normal ?? control.info.min ?? 0
            onPicked: value => control.picked(value)
        }
    }
    Component {
        id: choice
        Choice {
            id: buttons
            options: control.info.options ?? []
            current: control.value ?? ""
            label: control.info.label ?? ""
            // Show a list if the words wouldn't fit next to each other.
            asList: {
                let wide = 0;
                for (const option of options)
                    wide += option.label.length * Theme.textBody * 0.55 + Theme.s3 * 2;
                return options.length > 4 || wide > control.room;
            }
            onPicked: value => control.picked(value)
            onOpenChanged: if (open) Qt.callLater(() => Pages.scrollTo(buttons))
        }
    }
    Component {
        id: text
        TextControl {
            width: control.boxWidth
            info: control.info
            value: control.value ?? ""
            onPicked: value => control.picked(value)
        }
    }
    Component {
        id: list
        ListControl {
            width: Math.min(control.room, Math.round(460 * Theme.scale))
            info: control.info
            value: control.value ?? []
            onPicked: value => control.picked(value)
        }
    }
    Component {
        id: color
        ColorControl {
            value: control.value ?? "#808080"
            label: control.info.label ?? ""
            onPicked: value => control.picked(value)
        }
    }
    Component {
        id: palettes
        PaletteControl {
            width: control.room
            value: control.value ?? ""
            onPicked: value => control.picked(value)
        }
    }
    Component {
        id: keys
        KeysControl {
            width: control.boxWidth
            value: control.value ?? ""
            onPicked: value => control.picked(value)
        }
    }
}
