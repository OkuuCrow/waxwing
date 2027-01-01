// The to-do list. Type "essay friday 5pm" and it knows when it's due.

import QtQuick
import Quickshell
import qs.tokens
import qs.parts

Panel {
    id: panel
    name: "todo"
    panelWidth: Math.round(380 * Theme.scale)
    readonly property var list: Daemon.todo.filter(one => !one.done || !(Config.v["todo.hide_done"] ?? false))
    readonly property int waiting: Daemon.todo.filter(one => !one.done).length
    readonly property int finished: Daemon.todo.length - waiting
    property int editing: -1            // the line that's being changed
    onOpened: {
        editing = -1;
        box.input.forceActiveFocus();
    }

    function add(words) {
        if (words.trim() === "")
            return;
        Daemon.ask("todo.add", { text: words }, (answer, error) => {
            if (error)
                Daemon.happened("error", { text: error });
            else
                box.text = "";
        });
    }
    // "today, 17:00", "tomorrow" or "Fri 9 Jan"
    function when(item) {
        if (!item.due)
            return "";
        const day = new Date(item.due + "T12:00");
        const today = new Date();
        today.setHours(12, 0, 0, 0);
        const days = Math.round((day - today) / 86400000);
        let text = days === 0 ? qsTr("today") : days === 1 ? qsTr("tomorrow") : days === -1 ? qsTr("yesterday")
            : days > 1 && days < 7 ? day.toLocaleDateString(Qt.locale(), "dddd") : day.toLocaleDateString(Qt.locale(), "ddd d MMM");
        if (item.at)
            text += ", " + Format.time(new Date(item.due + "T" + item.at));
        return text;
    }

    Column {
        width: parent.width
        spacing: Theme.s2
        Field {
            id: box
            width: parent.width
            hint: qsTr("essay friday 5pm")
            label: qsTr("New thing to do")
            onAccepted: words => panel.add(words)
        }
        ScrollBox {
            width: parent.width
            height: Math.min(contentHeight, panel.room - Theme.control * 3 - Theme.s4 * 3)
            Column {
                width: parent.width
                Repeater {
                    model: panel.list
                    Item {
                        id: line
                        required property var modelData
                        required property int index
                        readonly property bool changing: panel.editing === modelData.place
                        width: parent.width
                        height: row.height
                        ListItem {
                            id: row
                            visible: !line.changing
                            width: parent.width
                            title: line.modelData.text
                            detail: panel.when(line.modelData)
                            opacity: line.modelData.done ? 0.55 : 1
                            icon: line.modelData.done ? "check" : "square"
                            tint: line.modelData.late ? Theme.hot : line.modelData.important ? Theme.tail : Theme.hue(line.index)
                            Accessible.role: Accessible.CheckBox
                            Accessible.checked: line.modelData.done
                            onClicked: {
                                if (!line.modelData.done)
                                    Shell.hop();
                                Daemon.ask("todo.done", { place: line.modelData.place, text: line.modelData.text, done: !line.modelData.done });
                            }
                            onRightClicked: panel.editing = line.modelData.place
                            IconButton {
                                visible: !line.modelData.done && (row.hovered || activeFocus || line.modelData.important)
                                icon: "star"
                                label: qsTr("Important")
                                iconColor: line.modelData.important ? Theme.tail : Theme.inkSoft
                                onClicked: Daemon.ask("todo.important", { place: line.modelData.place, text: line.modelData.text })
                            }
                            IconButton {
                                visible: row.hovered || activeFocus
                                icon: "edit"
                                label: qsTr("Change")
                                onClicked: panel.editing = line.modelData.place
                            }
                            IconButton {
                                visible: row.hovered || activeFocus
                                icon: "trash"
                                label: qsTr("Delete")
                                onClicked: Daemon.ask("todo.delete", { place: line.modelData.place, text: line.modelData.text })
                            }
                        }
                        // A line through finished things. It draws itself.
                        Rectangle {
                            visible: line.modelData.done && !line.changing
                            x: 40
                            y: Math.round(row.height / 2)
                            height: 1.5
                            color: Theme.inkSoft
                            width: Math.min(row.width - 60, words.width)
                            TextMetrics { id: words; text: line.modelData.text; font.family: Theme.font; font.pixelSize: Theme.textBody }
                        }
                        Field {
                            visible: line.changing
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width
                            label: qsTr("Change this")
                            onVisibleChanged: if (visible) { text = line.modelData.text; focusNow(); }
                            onAccepted: words => {
                                Daemon.ask("todo.edit", { place: line.modelData.place, text: line.modelData.text, to: words });
                                panel.editing = -1;
                            }
                            Keys.onEscapePressed: panel.editing = -1
                        }
                    }
                }
            }
        }
        Empty {
            visible: panel.list.length === 0
            width: parent.width
            text: qsTr("Nothing to do. Go look at some birds.")
        }
        Item {
            width: parent.width
            height: Theme.control
            visible: Daemon.todo.length > 0
            Label {
                anchors.verticalCenter: parent.verticalCenter
                soft: true
                small: true
                text: panel.waiting === 0 ? qsTr("All done!") : panel.waiting === 1 ? qsTr("1 thing left") : qsTr("%1 things left").arg(panel.waiting)
            }
            Btn {
                visible: panel.finished > 0
                anchors.right: parent.right
                flat: true
                text: qsTr("Clear what's done")
                onClicked: Daemon.ask("todo.clear")
            }
        }
    }
}
