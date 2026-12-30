// One event in the day's list.

import QtQuick
import qs.tokens
import qs.parts

Item {
    id: row
    property var event
    property color color_: Theme.ink
    property bool sure: false      // asks once before deleting
    height: Math.max(Theme.control + 6, words.height + 10)

    Rectangle {
        width: 3
        radius: 1
        height: parent.height - 12
        anchors.verticalCenter: parent.verticalCenter
        color: row.color_
    }
    Column {
        id: words
        anchors { left: parent.left; leftMargin: 12; right: bin.left; rightMargin: 4; verticalCenter: parent.verticalCenter }
        Label { width: parent.width; text: row.event.title }
        Label {
            width: parent.width
            small: true
            soft: true
            text: {
                const parts = [];
                if (row.event.all_day)
                    parts.push(qsTr("All day"));
                else
                    parts.push(Format.time(new Date(row.event.start)) + " – " + Format.time(new Date(row.event.end)));
                if (row.event.place)
                    parts.push(row.event.place);
                if (row.event.repeats)
                    parts.push(qsTr("repeats"));
                return parts.join("  ·  ");
            }
        }
    }
    HoverHandler { id: hover }
    Btn {
        id: bin
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        visible: !row.event.read_only && (hover.hovered || activeFocus || row.sure)
        flat: true
        danger: row.sure
        icon: "trash"
        text: row.sure ? (row.event.repeats ? qsTr("Delete all of them") : qsTr("Delete")) : ""
        Accessible.name: qsTr("Delete %1").arg(row.event.title)
        onClicked: {
            if (row.sure)
                Daemon.ask("calendar.delete", { file: row.event.file });
            else
                row.sure = true;
        }
    }
}
