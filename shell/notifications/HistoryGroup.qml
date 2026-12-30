// All the old notifications from one app. Shows the newest three until you
// ask for more.

import QtQuick
import qs.tokens
import qs.parts

Column {
    id: root
    property var entries: []
    readonly property var newest: entries[0] ?? ({})
    readonly property int few: 3
    property bool all: false

    HoverHandler { id: hover }

    Item {
        width: parent.width
        height: Theme.control
        NotificationPicture {
            id: picture
            x: Theme.s2
            anchors.verticalCenter: parent.verticalCenter
            size: Math.round(18 * Theme.scale)
            // The app's own icon here, not a picture from one message.
            entry: ({ icon: root.newest.icon, symbol: root.newest.symbol })
        }
        Label {
            anchors { left: picture.right; leftMargin: Theme.s2; right: buttons.left; verticalCenter: parent.verticalCenter }
            text: root.newest.app ?? ""
            soft: true
        }
        Row {
            id: buttons
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            // Out of the way until you point at the app or get here with Tab.
            opacity: hover.hovered || more.activeFocus || clear.activeFocus || menu.visible ? 1 : 0
            IconButton {
                id: more
                icon: "more"
                label: qsTr("Rules for %1").arg(root.newest.app ?? "")
                onClicked: menu.openAt(more)
            }
            IconButton {
                id: clear
                icon: "trash"
                label: qsTr("Clear %1").arg(root.newest.app ?? "")
                onClicked: NotificationStore.forget(root.entries.map(one => one.key))
            }
        }
        Menu {
            id: menu
            // These read the settings each time, so the marks are right.
            readonly property bool quiet: NotificationStore.listed("notifications.quiet", root.newest)
            readonly property bool never: NotificationStore.listed("notifications.never", root.newest)
            items: [
                { text: qsTr("Pop up like normal"), icon: "bell", marked: !quiet && !never, run: () => menu.choose(false, false) },
                { text: qsTr("Go straight to history"), icon: "bell-off", marked: quiet && !never, run: () => menu.choose(true, false) },
                { text: qsTr("Never show"), icon: "eye-off", marked: never, run: () => menu.choose(false, true) }
            ]
            function choose(quietly, not) {
                NotificationStore.setListed("notifications.quiet", root.newest, quietly);
                NotificationStore.setListed("notifications.never", root.newest, not);
            }
        }
    }
    Repeater {
        model: (root.all ? root.entries : root.entries.slice(0, root.few)).map(one => one.key)
        HistoryItem {
            required property string modelData
            width: root.width
            entry: root.entries.find(one => one.key === modelData) ?? ({})
        }
    }
    Btn {
        visible: root.entries.length > root.few
        flat: true
        text: root.all ? qsTr("Show fewer") : qsTr("%1 more").arg(root.entries.length - root.few)
        icon: root.all ? "chevron-up" : "chevron-down"
        onClicked: root.all = !root.all
    }
}
