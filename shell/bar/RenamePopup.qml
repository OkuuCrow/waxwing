// A small box for naming a workspace.

import QtQuick
import Quickshell
import qs.tokens
import qs.parts

PopupWindow {
    id: popup
    property var workspace
    function openAt(item, name, id) {
        workspace = id;
        anchor.item = item;
        field.text = name;
        visible = true;
        Qt.callLater(() => field.focusNow());
    }
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    anchor.margins.top: 4
    grabFocus: true
    color: "transparent"
    implicitWidth: 220
    implicitHeight: field.height + 12
    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusButton
        color: Theme.ground
        border.width: 1
        border.color: Theme.line
        Field {
            id: field
            anchors.centerIn: parent
            width: parent.width - 12
            hint: qsTr("Workspace name")
            Keys.onEscapePressed: popup.visible = false
            onAccepted: name => {
                const which = { Id: popup.workspace };
                if (name.trim() === "")
                    Daemon.niriDo("UnsetWorkspaceName", { reference: which });
                else
                    Daemon.niriDo("SetWorkspaceName", { name: name.trim(), workspace: which });
                popup.visible = false;
            }
        }
    }
}
