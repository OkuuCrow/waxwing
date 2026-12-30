// Installed plugins, and what each one says it needs.

import QtQuick
import Quickshell
import qs.tokens
import qs.parts

Column {
    id: page
    readonly property var enabled: Config.v["plugins.enabled"] ?? []
    Component.onCompleted: Plugins.refresh()

    function turn(id, wanted) {
        Daemon.set("plugins.enabled", wanted ? enabled.concat([id]) : enabled.filter(other => other !== id));
    }

    Row {
        width: parent.width
        spacing: Theme.s2
        bottomPadding: Theme.s3
        Icon {
            id: mark
            name: "warning"
            color: Theme.warn
            y: 1
        }
        Label {
            width: parent.width - mark.width - Theme.s2
            text: qsTr("Plugins are programs. They run with your permissions, so one can read your files and use the internet, whatever it says below. Only switch on ones you trust.")
            wrapMode: Text.WordWrap
        }
    }
    Repeater {
        model: Plugins.list
        Column {
            id: slot
            required property var modelData
            width: page.width
            Line {
                width: parent.width
                title: slot.modelData.name || slot.modelData.id
                help: slot.modelData.about
                Toggle {
                    label: slot.modelData.name || slot.modelData.id
                    on: page.enabled.includes(slot.modelData.id)
                    onToggled: on => page.turn(slot.modelData.id, on)
                }
            }
            Label {
                width: parent.width
                text: slot.modelData.uses.length > 0 ? qsTr("Says it uses: %1").arg(slot.modelData.uses.join(", ")) : qsTr("Doesn't say what it uses.")
                small: true
                wrapMode: Text.WordWrap
            }
            Label {
                width: parent.width
                text: Helpers.short(slot.modelData.path)
                small: true
                soft: true
                wrapMode: Text.WrapAnywhere
            }
            Item {
                width: parent.width
                height: look.height + Theme.s3
                TextButton {
                    id: look
                    x: -3
                    y: 2
                    text: qsTr("Look at the source")
                    onClicked: Daemon.ask("open", { path: slot.modelData.path })
                }
            }
        }
    }
    Label {
        visible: Plugins.list.length === 0
        width: parent.width
        text: qsTr("No plugins installed. Each one is a folder in %1.").arg(Helpers.short(Helpers.config) + "/plugins")
        soft: true
        wrapMode: Text.WordWrap
    }
    // Switching one on is only half of it.
    Label {
        visible: Plugins.list.some(plugin => plugin.kind === "bar" && page.enabled.includes(plugin.id))
        width: parent.width
        topPadding: Theme.s2
        text: qsTr("Bar widgets from plugins show up in the list on the Bar page.")
        soft: true
        wrapMode: Text.WordWrap
    }
}
