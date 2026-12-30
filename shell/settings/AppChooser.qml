// A search box and a list of installed apps to pick from.

import QtQuick
import Quickshell
import qs.tokens
import qs.parts

Column {
    id: chooser
    property var skip: []
    signal chosen(var entry)
    readonly property var found: {
        const text = box.text.trim().toLowerCase();
        return Array.from(DesktopEntries.applications.values)
            .filter(entry => !entry.noDisplay && !skip.includes(entry.id) && entry.name.toLowerCase().includes(text))
            .sort((a, b) => a.name.localeCompare(b.name));
    }
    spacing: Theme.s1
    bottomPadding: Theme.s3
    Component.onCompleted: box.focusNow()

    Field {
        id: box
        width: Math.min(parent.width, Math.round(320 * Theme.scale))
        hint: qsTr("Search apps")
        onAccepted: if (chooser.found.length > 0) chooser.chosen(chooser.found[0])
    }
    ListView {
        x: -Theme.s2
        width: parent.width + Theme.s2 * 2
        height: Math.min(contentHeight, Math.round(260 * Theme.scale))
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: chooser.found
        delegate: ListItem {
            required property var modelData
            width: ListView.view.width
            image: Quickshell.iconPath(modelData.icon, "application-x-executable")
            title: modelData.name
            detail: modelData.comment
            onClicked: chooser.chosen(modelData)
        }
    }
    Label {
        visible: chooser.found.length === 0
        text: qsTr("No app matches that.")
        soft: true
    }
}
