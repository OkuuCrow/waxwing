// The menu of a tray icon, drawn in our style.

import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.tokens
import qs.parts

Panel {
    id: panel
    name: "tray"
    panelWidth: 260
    // Menus inside menus. The last one in the list is showing.
    property var path: []
    onOpened: path = [Shell.panelInfo]
    readonly property var infoNow: Shell.panelInfo
    onInfoNowChanged: path = [infoNow]

    QsMenuOpener {
        id: opener
        menu: panel.path[panel.path.length - 1] ?? null
    }
    Column {
        width: parent.width
        ListItem {
            visible: panel.path.length > 1
            width: parent.width
            icon: "chevron-left"
            title: qsTr("Back")
            onClicked: panel.path = panel.path.slice(0, -1)
        }
        Repeater {
            model: opener.children
            Item {
                id: entry
                required property var modelData
                width: parent.width
                height: modelData.isSeparator ? 9 : Theme.control
                Hairline { visible: entry.modelData.isSeparator; width: parent.width; anchors.verticalCenter: parent.verticalCenter }
                ListItem {
                    visible: !entry.modelData.isSeparator
                    anchors.fill: parent
                    title: entry.modelData.text
                    image: entry.modelData.icon
                    clickable: entry.modelData.enabled
                    opacity: entry.modelData.enabled ? 1 : 0.5
                    onClicked: {
                        if (!entry.modelData.enabled)
                            return;
                        if (entry.modelData.hasChildren) {
                            panel.path = panel.path.concat([entry.modelData]);
                        } else {
                            entry.modelData.triggered();
                            Shell.panel = "";
                        }
                    }
                    Icon {
                        visible: entry.modelData.hasChildren || entry.modelData.checkState === Qt.Checked
                        name: entry.modelData.hasChildren ? "chevron-right" : "check"
                        size: 12
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }
        }
        Empty {
            visible: opener.children.values.length === 0
            width: parent.width
            text: qsTr("This app's menu is empty.")
        }
    }
}
