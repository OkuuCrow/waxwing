// One copied thing: text, a link, a colour, a file or a picture.

import QtQuick
import Quickshell
import qs.tokens
import qs.parts

ListItem {
    id: item
    property var entry: ({})
    readonly property string what: entry.kind === "image" ? "image" : entry.what ?? "text"
    readonly property bool busy: selected || hovered
    signal pin
    signal forget
    signal open
    signal readCode

    activeFocusOnTab: false
    implicitHeight: what === "image" ? 84 : Math.max(Theme.control + Theme.s2, words.implicitHeight + Theme.s3)
    Accessible.name: what === "image" ? qsTr("Picture") : entry.text ?? ""
    icon: ({ link: "link", file: "file", text: "clipboard" })[what] ?? ""

    // A square of the colour, for colours.
    Rectangle {
        parent: item
        visible: item.what === "colour"
        x: Theme.s2 + 1
        anchors.verticalCenter: parent.verticalCenter
        width: Theme.icon + 2
        height: width
        radius: Theme.radiusField
        color: item.what === "colour" ? item.entry.text.trim() : "transparent"
        border.width: 1
        border.color: Theme.line
    }
    Image {
        parent: item
        visible: item.what === "image"
        source: visible && item.entry.path ? Apps.fileUrl(item.entry.path) : ""
        x: Theme.s2
        anchors.verticalCenter: parent.verticalCenter
        height: 72
        width: 200
        sourceSize: Qt.size(400, 144)
        fillMode: Image.PreserveAspectFit
        horizontalAlignment: Image.AlignLeft
        asynchronous: true
    }
    Label {
        id: words
        parent: item
        visible: item.what !== "image"
        anchors { left: parent.left; leftMargin: Theme.icon + Theme.s3 * 2; right: side.left; rightMargin: Theme.s3; verticalCenter: parent.verticalCenter }
        // Spaces and new lines are squeezed so more of it fits.
        text: {
            const line = (item.entry.text ?? "").replace(/\s+/g, " ");
            // Files are copied like "file:///home/me/my%20file".
            return item.what === "file" ? line.replace(/file:\/\//g, "").replace(/%20/g, " ") : line;
        }
        mono: item.what === "colour"
        wrapMode: Text.Wrap
        maximumLineCount: item.what === "text" ? 2 : 1
    }
    Row {
        id: side
        parent: item
        anchors { right: parent.right; rightMargin: Theme.s2; verticalCenter: parent.verticalCenter }
        Label {
            visible: !item.busy
            anchors.verticalCenter: parent.verticalCenter
            text: Format.ago(item.entry.time ?? 0, Shell.now.getTime() / 1000)
            soft: true
            small: true
            rightPadding: Theme.s2
        }
        IconButton {
            visible: item.busy && (item.what === "link" || item.what === "file")
            icon: item.what === "file" ? "folder" : "globe"
            label: qsTr("Open")
            activeFocusOnTab: false
            onClicked: item.open()
        }
        IconButton {
            visible: item.busy && item.what === "image"
            icon: "qr"
            label: qsTr("Read the QR code in it")
            activeFocusOnTab: false
            onClicked: item.readCode()
        }
        IconButton {
            visible: item.busy || (item.entry.pinned ?? false)
            icon: item.entry.pinned && item.busy ? "unpin" : "pin"
            label: item.entry.pinned ? qsTr("Unpin") : qsTr("Pin")
            activeFocusOnTab: false
            onClicked: item.pin()
        }
        IconButton {
            visible: item.busy
            icon: "trash"
            label: qsTr("Remove")
            activeFocusOnTab: false
            onClicked: item.forget()
        }
    }
}
