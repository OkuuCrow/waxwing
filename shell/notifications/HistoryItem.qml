// One old notification in the panel. New ones have a bold title.

import QtQuick
import qs.tokens
import qs.parts

Rectangle {
    id: item
    property var entry: ({})
    property bool showApp: false
    property bool open: false           // shows all of the text
    property int focusReason: Qt.OtherFocusReason
    readonly property bool canOpen: body.truncated || title.truncated || open || !buttons.empty

    implicitHeight: Math.max(words.height, picture.visible ? picture.y - Theme.s2 + picture.height : 0) + Theme.s2 * 2
    radius: Theme.radiusButton
    color: hover.hovered ? Theme.raised : "transparent"
    activeFocusOnTab: true
    onActiveFocusChanged: if (activeFocus && !mouse.pressed) focusReason = Qt.TabFocusReason
    Accessible.role: Accessible.ListItem
    Accessible.name: (entry.title ?? "") + ", " + (entry.body ?? "")
    Keys.onReturnPressed: press()
    Keys.onSpacePressed: press()
    Keys.onDeletePressed: NotificationStore.forget([entry.key])

    // Goes to what it's about, or shows the rest of the text.
    function press() {
        if (NotificationStore.activate(entry.key))
            Shell.panel = "";
        else if (canOpen)
            open = !open;
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        cursorShape: item.canOpen ? Qt.PointingHandCursor : Qt.ArrowCursor
        onPressed: item.focusReason = Qt.MouseFocusReason
        onClicked: event => event.button === Qt.MiddleButton ? NotificationStore.forget([item.entry.key]) : item.press()
    }
    Rectangle {
        visible: item.entry.critical ?? false
        x: 1
        y: Theme.s2
        width: 3
        height: parent.height - Theme.s2 * 2
        radius: 1
        color: Theme.tail
    }
    NotificationPicture {
        id: picture
        visible: (item.entry.image ?? "") !== "" && hasPicture
        anchors { right: parent.right; rightMargin: Theme.s2; top: time.bottom; topMargin: Theme.s1 }
        size: Math.round(36 * Theme.scale)
        entry: item.entry
    }
    Column {
        id: words
        x: Theme.s2 + 2
        y: Theme.s2
        width: parent.width - x - Theme.s2 - (picture.visible ? picture.width + Theme.s2 : 0)
        spacing: 1
        Label {
            id: title
            width: parent.width - (picture.visible ? 0 : time.width + Theme.s2)
            text: item.entry.title ?? ""
            bold: !(item.entry.seen ?? true)
            wrapMode: Text.Wrap
            maximumLineCount: item.open ? 6 : 1
        }
        Label {
            id: body
            visible: text !== ""
            width: parent.width
            text: item.entry.body ?? ""
            soft: true
            wrapMode: Text.Wrap
            maximumLineCount: item.open ? 40 : 2
        }
        Item {
            visible: item.open && !buttons.empty
            width: 1
            height: Theme.s1
        }
        NotificationButtons {
            id: buttons
            width: parent.width
            visible: item.open && !empty
            entry: item.entry
        }
    }
    Label {
        id: time
        anchors { right: parent.right; rightMargin: Theme.s2 + 2; top: parent.top; topMargin: Theme.s2 + 1 }
        opacity: remove.opacity > 0 ? 0 : 1
        text: Format.ago(item.entry.time ?? 0, Shell.now.getTime() / 1000)
        soft: true
        small: true
    }
    IconButton {
        id: remove
        anchors { right: parent.right; rightMargin: 2; top: parent.top; topMargin: 2 }
        implicitHeight: Math.round(24 * Theme.scale)
        opacity: hover.hovered || activeFocus ? 1 : 0
        icon: "close"
        label: qsTr("Remove")
        onClicked: NotificationStore.forget([item.entry.key])
    }
    HoverHandler { id: hover }
    Focus {}
}
