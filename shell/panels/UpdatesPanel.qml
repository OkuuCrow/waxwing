// What can be updated. The button opens a terminal, so you see everything
// that happens and type your password there.

import QtQuick
import qs.tokens
import qs.parts

Panel {
    id: panel
    name: "updates"
    panelWidth: Math.round(340 * Theme.scale)
    readonly property var lists: Daemon.updates?.lists ?? []
    readonly property bool checking: Daemon.updates?.checking ?? false
    onOpened: if (!Daemon.updates) Daemon.ask("updates.check")

    ScrollBox {
        width: parent.width
        height: Math.min(contentHeight, panel.room - Theme.s4 * 2)
        Column {
            width: parent.width
            spacing: Theme.s2
            Repeater {
                model: panel.lists
                Column {
                    id: list
                    required property var modelData
                    width: parent.width
                    spacing: Theme.s1
                    Item {
                        width: parent.width
                        height: Theme.control
                        Label {
                            anchors { left: parent.left; right: go.left; rightMargin: Theme.s2; verticalCenter: parent.verticalCenter }
                            bold: true
                            text: list.modelData.from + ", " + list.modelData.names.length
                        }
                        Btn {
                            id: go
                            anchors.right: parent.right
                            icon: "terminal"
                            text: qsTr("Update")
                            onClicked: {
                                Shell.panel = "";
                                Daemon.ask("updates.install", { from: list.modelData.from });
                            }
                        }
                    }
                    Label {
                        width: parent.width
                        soft: true
                        small: true
                        wrapMode: Text.WordWrap
                        text: {
                            const names = list.modelData.names;
                            const rest = names.length - 24;
                            return names.slice(0, 24).join(", ") + (rest > 0 ? " " + qsTr("and %1 more").arg(rest) : "");
                        }
                    }
                }
            }
            Empty {
                visible: panel.lists.length === 0
                width: parent.width
                text: panel.checking ? qsTr("Looking. This can take a minute.") : qsTr("Everything is up to date.")
            }
            Hairline { width: parent.width }
            Item {
                width: parent.width
                height: Theme.control
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    soft: true
                    small: true
                    text: Daemon.updates?.checked > 0 ? qsTr("Looked %1").arg(Format.ago(Daemon.updates.checked, Shell.now.getTime() / 1000)) : ""
                }
                Btn {
                    anchors.right: parent.right
                    flat: true
                    icon: "refresh"
                    enabled: !panel.checking
                    text: panel.checking ? qsTr("Looking...") : qsTr("Look again")
                    onClicked: Daemon.ask("updates.check")
                }
            }
        }
    }
}
