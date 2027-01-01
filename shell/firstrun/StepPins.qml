// Step 4: tick the apps you want on the bar.

import QtQuick
import Quickshell
import qs.tokens
import qs.parts

Item {
    id: step
    readonly property var pins: Config.v["pins.apps"] ?? []
    // The pinned apps that are really installed.
    readonly property var pinned: pins.map(id => Apps.entry(id)?.id).filter(id => id)
    readonly property var apps: {
        const text = search.text.toLowerCase();
        return DesktopEntries.applications.values
            .filter(app => !app.noDisplay && app.name.toLowerCase().includes(text))
            .sort((a, b) => a.name.localeCompare(b.name));
    }

    function flip(app) {
        if (pinned.includes(app.id))
            Daemon.set("pins.apps", pins.filter(id => Apps.entry(id)?.id !== app.id));
        else
            Daemon.set("pins.apps", pins.concat(app.id));
    }

    Field {
        id: search
        width: parent.width
        hint: qsTr("Search your apps")
    }
    ScrollBox {
        id: scroll
        y: search.height + Theme.s2
        width: parent.width
        height: parent.height - y
        Grid {
            id: grid
            width: parent.width - Theme.s2
            columns: 2
            columnSpacing: Theme.s2
            Repeater {
                model: step.apps
                ListItem {
                    id: row
                    required property var modelData
                    readonly property bool on: step.pinned.includes(modelData.id)
                    width: (grid.width - grid.columnSpacing) / 2
                    title: modelData.name
                    image: Apps.icon(modelData.id)
                    marked: on
                    Accessible.role: Accessible.CheckBox
                    Accessible.checked: on
                    onActiveFocusChanged: if (activeFocus) scroll.reveal(row)
                    onClicked: step.flip(modelData)
                    Icon {
                        name: row.on ? "check" : ""
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }
        }
        Empty {
            width: parent.width
            visible: step.apps.length === 0
            text: qsTr("No app with that name.")
        }
    }
}
