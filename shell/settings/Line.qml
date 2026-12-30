// One line on a page: words on the left, a control on the right. If the
// control doesn't fit beside the words, it goes under them.

import QtQuick
import qs.tokens
import qs.parts

Item {
    id: line
    property string title: ""
    property string help: ""
    property string problem: ""
    property bool changed: false
    property bool wide: false          // always put the control under the words
    property bool bold: false
    property bool tight: false         // no space above and below
    readonly property int pad: tight ? 0 : Theme.s2
    default property alias control: holder.data
    signal reset

    readonly property real taken: holder.childrenRect.width
    readonly property bool below: wide || taken > width * 0.6 || (taken > 0 && width - taken < 130 * Theme.scale)
    implicitWidth: 400
    implicitHeight: (below && holder.childrenRect.height > 0 ? words.height + Theme.s2 + holder.height : Math.max(words.height, holder.height)) + pad * 2

    // Shows for a moment where a search result is, and puts the keyboard there.
    function pointOut() {
        const control = holder.nextItemInFocusChain(true);
        if (control)
            control.forceActiveFocus();
        flash.opacity = 1;
        fade.restart();
    }
    Rectangle {
        id: flash
        anchors.fill: parent
        anchors.leftMargin: -Theme.s2
        anchors.rightMargin: -Theme.s2
        radius: Theme.radiusButton
        color: Theme.raised
        opacity: 0
        Behavior on opacity { NumberAnimation { duration: Theme.open } }
        Rectangle {
            width: 3
            height: parent.height
            radius: 1
            color: Theme.tip
        }
        Timer {
            id: fade
            interval: 2200
            onTriggered: flash.opacity = 0
        }
    }

    // A dot in the margin means you changed this one.
    Rectangle {
        visible: line.changed
        x: -Theme.s3
        y: words.y + Math.round((heading.height - height) / 2)
        width: 5
        height: 5
        radius: 2.5
        color: Theme.inkSoft
    }

    Column {
        id: words
        y: line.below ? line.pad : Math.round((line.height - height) / 2)
        width: line.below ? line.width : line.width - holder.width - Theme.s4

        Row {
            id: heading
            spacing: Theme.s2
            Label {
                width: Math.min(implicitWidth, words.width - (undo.visible ? undo.width + Theme.s2 : 0))
                text: line.title
                bold: line.bold
                wrapMode: Text.WordWrap
                anchors.verticalCenter: parent.verticalCenter
            }
            TextButton {
                id: undo
                visible: line.changed
                text: qsTr("Reset")
                label: qsTr("Reset %1").arg(line.title)
                onClicked: line.reset()
            }
        }
        Label {
            visible: line.help !== ""
            width: parent.width
            text: line.help
            soft: true
            small: true
            wrapMode: Text.WordWrap
        }
        Label {
            visible: line.problem !== ""
            width: parent.width
            text: line.problem
            color: Theme.hot
            small: true
            wrapMode: Text.WordWrap
        }
    }
    Item {
        id: holder
        x: line.below ? 0 : line.width - width
        y: line.below ? words.y + words.height + Theme.s2 : Math.round((line.height - height) / 2)
        width: childrenRect.width
        height: childrenRect.height
    }
}
