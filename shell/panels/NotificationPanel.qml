// Everything that notified you, sorted by app.

import QtQuick
import Quickshell
import qs.tokens
import qs.parts
import qs.notifications

Panel {
    id: panel
    name: "notifications"
    panelWidth: Math.round(400 * Theme.scale)

    readonly property var history: NotificationStore.history
    readonly property bool canSearch: history.length > 12
    readonly property var found: {
        const typed = search.text.trim().toLowerCase();
        if (!canSearch || typed === "")
            return history;
        return history.filter(one => (one.app + " " + one.title + " " + one.body).toLowerCase().includes(typed));
    }
    // One list for each app. The app with the newest one comes first.
    readonly property var groups: {
        const byApp = {};
        for (const one of found) {
            const app = one.appId || one.app;
            byApp[app] = (byApp[app] ?? []).concat([one]);
        }
        return byApp;
    }

    // They only count as seen after you close the panel, so the new ones
    // are bold while you look.
    onWantedChanged: if (!wanted) NotificationStore.markSeen()
    onOpened: search.text = ""

    // Why it's quiet, if it isn't because of the switch.
    readonly property string reason: {
        if (!Shell.dnd || Config.v["notifications.dnd"])
            return "";
        if (Shell.sharing)
            return qsTr("Quiet while you share the screen.");
        if (Shell.scheduled)
            return qsTr("Quiet until %1.").arg(Config.v["notifications.dnd_to"]);
        return qsTr("Quiet while something is fullscreen.");
    }

    Column {
        width: parent.width
        spacing: Theme.s2

        Item {
            width: parent.width
            height: Theme.control
            Label {
                anchors.verticalCenter: parent.verticalCenter
                x: Theme.s1
                text: qsTr("Notifications")
                heading: true
            }
            Btn {
                anchors.right: parent.right
                visible: panel.history.length > 0
                flat: true
                text: qsTr("Clear all")
                onClicked: NotificationStore.forgetAll()
            }
        }
        Item {
            width: parent.width
            height: quietWords.height + Theme.s2
            Column {
                id: quietWords
                x: Theme.s1
                width: parent.width - quiet.width - Theme.s3
                anchors.verticalCenter: parent.verticalCenter
                Label { text: qsTr("Do Not Disturb") }
                Label {
                    visible: text !== ""
                    width: parent.width
                    text: panel.reason
                    soft: true
                    small: true
                }
            }
            Toggle {
                id: quiet
                anchors { right: parent.right; rightMargin: Theme.s2; verticalCenter: parent.verticalCenter }
                label: qsTr("Do Not Disturb")
                on: Config.v["notifications.dnd"] ?? false
                onToggled: on => Daemon.set("notifications.dnd", on)
            }
        }
        Field {
            id: search
            visible: panel.canSearch
            width: parent.width
            hint: qsTr("Search")
        }
        Hairline { width: parent.width }

        ScrollBox {
            id: box
            visible: panel.found.length > 0
            width: parent.width
            height: Math.min(contentHeight, panel.room - Theme.control * 5)
            Column {
                width: box.width
                spacing: Theme.s2
                Repeater {
                    model: ScriptModel { values: Object.keys(panel.groups) }
                    HistoryGroup {
                        required property string modelData
                        width: parent.width
                        entries: panel.groups[modelData] ?? []
                    }
                }
            }
        }
        Empty {
            visible: panel.found.length === 0
            width: parent.width
            text: panel.history.length === 0 ? qsTr("Nothing new.") : qsTr("Nothing like that.")
        }
    }
}
