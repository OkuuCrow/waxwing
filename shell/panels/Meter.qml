// One part of the system panel: a name, a number, a temperature and a graph.

import QtQuick
import qs.tokens
import qs.parts

Column {
    id: meter
    property string title: ""
    property string detail: ""
    property string value: ""
    property var temp: null
    property var history: []
    property string note: ""
    property bool warn: false
    property int hue: 1
    property bool quiet: false       // no graph, for things that are asleep
    default property alias extra: more.data
    spacing: 6

    Item {
        width: parent.width
        height: Math.max(name.height, number.height)
        Label { id: name; text: meter.title; bold: true; anchors.baseline: number.baseline }
        Label {
            anchors { left: name.right; leftMargin: Theme.s2; right: heat.left; rightMargin: Theme.s2; baseline: number.baseline }
            text: meter.detail
            soft: true
            small: true
        }
        Label {
            id: heat
            visible: text !== ""
            anchors { right: number.left; rightMargin: visible ? Theme.s3 : 0; baseline: number.baseline }
            text: Format.temp(meter.temp)
            mono: true
            soft: true
        }
        Label {
            id: number
            anchors.right: parent.right
            text: meter.value
            heading: true
            mono: true
            color: meter.warn ? Theme.warn : Theme.ink
        }
    }
    Graph {
        visible: !meter.quiet
        width: parent.width
        height: 44
        count: 120
        values: meter.history
        filled: true
        color: meter.warn ? Theme.warn : Theme.hue(meter.hue)
    }
    Column {
        id: more
        width: parent.width
        visible: children.length > 0
    }
    Label {
        visible: meter.note !== ""
        width: parent.width
        text: meter.note
        soft: true
        small: true
        wrapMode: Text.WordWrap
    }
}
