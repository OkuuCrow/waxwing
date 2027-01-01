// How long you used each app. Only counted when it's switched on, and only
// kept on this computer.

import QtQuick
import qs.tokens
import qs.parts

Panel {
    id: panel
    name: "screentime"
    panelWidth: Math.round(340 * Theme.scale)
    property var week: []
    property int chosen: 6
    readonly property var day: week[chosen] ?? null
    readonly property bool on: Config.v["screentime.on"] ?? false
    readonly property real most: Math.max(1, ...week.map(one => one.total))
    onOpened: {
        chosen = 6;
        Daemon.ask("screentime", {}, answer => week = answer ?? []);
    }

    Column {
        width: parent.width
        spacing: Theme.s2
        // ---- One bar for each day. Click one to see it.
        Row {
            id: days
            width: parent.width
            height: Math.round(110 * Theme.scale)
            Repeater {
                model: panel.week
                Item {
                    id: column
                    required property var modelData
                    required property int index
                    width: days.width / 7
                    height: days.height
                    Accessible.role: Accessible.Button
                    Accessible.name: name.text + ", " + Format.length(modelData.total)
                    activeFocusOnTab: true
                    Keys.onReturnPressed: panel.chosen = index
                    Rectangle {
                        anchors { bottom: name.top; bottomMargin: Theme.s1; horizontalCenter: parent.horizontalCenter }
                        width: Math.round(parent.width * 0.5)
                        height: Math.max(2, (days.height - name.height - Theme.s1) * column.modelData.total / panel.most)
                        radius: 2
                        color: column.index === panel.chosen ? Theme.tip : column.activeFocus || spot.containsMouse ? Theme.inkSoft : Theme.line
                    }
                    Label {
                        id: name
                        anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
                        small: true
                        soft: column.index !== panel.chosen
                        text: new Date(column.modelData.day + "T12:00").toLocaleDateString(Qt.locale(), "ddd")
                    }
                    MouseArea { id: spot; anchors.fill: parent; hoverEnabled: true; onClicked: panel.chosen = column.index }
                }
            }
        }
        Label {
            visible: panel.day !== null
            bold: true
            text: panel.day ? new Date(panel.day.day + "T12:00").toLocaleDateString(Qt.locale(), "dddd") + ", " + Format.length(panel.day.total) : ""
        }
        Column {
            width: parent.width
            Repeater {
                model: panel.day?.apps.slice(0, 8) ?? []
                ListItem {
                    id: app
                    required property var modelData
                    readonly property var entry: Apps.entry(modelData.app)
                    width: parent.width
                    clickable: false
                    title: Apps.name(modelData.app)
                    image: entry ? Apps.picture(entry.icon || entry.id) : ""
                    icon: image === "" ? "window" : ""
                    Label { soft: true; mono: true; text: Format.length(app.modelData.seconds); anchors.verticalCenter: parent.verticalCenter }
                }
            }
        }
        Empty {
            visible: (panel.day?.total ?? 0) === 0
            width: parent.width
            text: panel.on ? qsTr("Nothing counted that day.") : qsTr("Counting is off.")
        }
        Hairline { width: parent.width }
        Item {
            width: parent.width
            height: Theme.control
            Label { anchors.verticalCenter: parent.verticalCenter; text: qsTr("Count my screen time") }
            Toggle {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                label: qsTr("Count my screen time")
                on: panel.on
                onToggled: on => Daemon.set("screentime.on", on)
            }
        }
        Btn {
            visible: panel.week.some(one => one.total > 0)
            flat: true
            danger: sure
            property bool sure: false
            text: sure ? qsTr("Delete all of it for good") : qsTr("Forget all of it")
            onClicked: {
                if (sure) {
                    Daemon.ask("screentime.forget");
                    panel.week = panel.week.map(one => ({ day: one.day, total: 0, apps: [] }));
                }
                sure = !sure;
            }
        }
    }
}
