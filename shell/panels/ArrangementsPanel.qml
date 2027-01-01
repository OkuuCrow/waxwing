// Saved workspaces. Opening one starts its apps again, in the same columns.

import QtQuick
import qs.tokens
import qs.parts

Panel {
    id: panel
    name: "arrangements"
    panelWidth: Math.round(330 * Theme.scale)
    property var list: []
    property string words: ""
    function refresh() {
        Daemon.ask("arrangement.list", {}, answer => list = answer ?? []);
    }
    function save() {
        const name = field.text.trim();
        if (name === "")
            return;
        Daemon.ask("arrangement.save", { name: name }, (count, error) => {
            words = error || qsTr("Saved %1 with %n window(s).", "", count).arg(name);
            if (!error)
                field.text = "";
            refresh();
        });
    }
    onOpened: {
        words = "";
        refresh();
    }

    Column {
        width: parent.width
        spacing: Theme.s1
        Repeater {
            model: panel.list
            ListItem {
                id: line
                required property var modelData
                width: parent.width
                icon: "layout"
                title: modelData.name
                detail: modelData.apps.map(app => Apps.name(app)).join(", ")
                onClicked: {
                    Shell.panel = "";
                    Daemon.ask("arrangement.open", { name: modelData.name });
                }
                IconButton {
                    icon: "trash"
                    label: qsTr("Delete %1").arg(line.modelData.name)
                    onClicked: Daemon.ask("arrangement.delete", { name: line.modelData.name }, () => panel.refresh())
                }
            }
        }
        Empty {
            visible: panel.list.length === 0
            width: parent.width
            text: qsTr("Line up some apps on a workspace, then save it here. Next time they all open with one click.")
        }
        Hairline { width: parent.width }
        Item { width: 1; height: Theme.s1 }
        Row {
            width: parent.width
            spacing: Theme.s1
            Field {
                id: field
                width: parent.width - go.width - Theme.s1
                hint: qsTr("Name this workspace, like homework")
                onAccepted: panel.save()
            }
            Btn { id: go; text: qsTr("Save"); primary: field.text.trim() !== ""; onClicked: panel.save() }
        }
        Label {
            visible: panel.words !== ""
            width: parent.width
            topPadding: Theme.s1
            wrapMode: Text.WordWrap
            soft: true
            text: panel.words
        }
    }
}
