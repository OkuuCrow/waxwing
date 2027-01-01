// Pick one from a few. Shows them side by side if they fit, or as a list
// that opens when there are a lot.
// options is [{ value, label }], current is a value.

import QtQuick
import qs.tokens

Item {
    id: choice
    property var options: []
    property var current
    property string label: ""
    signal picked(var value)

    property bool asList: options.length > 4
    property bool open: false
    implicitWidth: asList ? Math.round(220 * Theme.scale) : row.implicitWidth
    implicitHeight: asList ? Theme.control + (open ? list.height + 4 : 0) : Theme.control
    Accessible.role: Accessible.RadioButton
    Accessible.name: label

    // The plate behind the chosen one slides over to the next.
    Rectangle {
        id: plate
        readonly property int place: choice.options.findIndex(option => option.value === choice.current)
        readonly property var target: { repeater.count; row.width; return place < 0 ? null : repeater.itemAt(place); }
        visible: !choice.asList && target !== null && Theme.lively > 0
        x: target?.x ?? 0
        width: target?.width ?? 0
        height: Theme.control
        radius: Theme.radiusButton
        color: Theme.lit
        // Only slide after a change, not when the page opens.
        property bool ready: false
        Timer { interval: 300; running: true; onTriggered: plate.ready = true }
        Behavior on x { enabled: plate.ready; NumberAnimation { duration: Theme.open; easing.type: Theme.curve; easing.overshoot: 1.2 } }
        Behavior on width { enabled: plate.ready; NumberAnimation { duration: Theme.open; easing.type: Theme.curve; easing.overshoot: 1.2 } }
    }
    Row {
        id: row
        visible: !choice.asList
        spacing: 0
        Repeater {
            id: repeater
            model: choice.asList ? [] : choice.options
            Btn {
                required property var modelData
                readonly property bool chosen: modelData.value === choice.current
                text: modelData.label
                flat: true
                Accessible.name: choice.label + ": " + modelData.label
                contentColor: chosen ? Theme.ink : Theme.inkSoft
                onClicked: choice.picked(modelData.value)
                Rectangle {
                    visible: parent.chosen && Theme.lively === 0
                    anchors { bottom: parent.bottom; left: parent.left; right: parent.right; leftMargin: Theme.s2; rightMargin: Theme.s2 }
                    height: 2
                    color: Theme.tip
                }
            }
        }
    }

    Btn {
        visible: choice.asList
        width: parent.width
        text: choice.options.find(option => option.value === choice.current)?.label ?? ""
        icon: choice.open ? "chevron-up" : "chevron-down"
        Accessible.name: choice.label + ": " + text
        onClicked: choice.open = !choice.open
    }
    Rectangle {
        id: list
        visible: choice.open && choice.asList
        y: Theme.control + 4
        width: parent.width
        height: column.implicitHeight + 8
        radius: Theme.radiusButton
        color: Theme.raised
        Column {
            id: column
            y: 4
            width: parent.width
            Repeater {
                model: choice.open ? choice.options : []
                ListItem {
                    required property var modelData
                    width: column.width
                    title: modelData.label
                    marked: modelData.value === choice.current
                    onClicked: {
                        choice.open = false;
                        choice.picked(modelData.value);
                    }
                }
            }
        }
    }
}
