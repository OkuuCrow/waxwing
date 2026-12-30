// A right-click menu. Give it items like
// [{ text: "Unpin", icon: "unpin", run: () => ... }, { line: true }]
// then call openAt(item).

import QtQuick
import Quickshell
import qs.tokens

PopupWindow {
    id: menu
    property var items: []

    function openAt(item) {
        anchor.item = item;
        visible = true;
        anchor.updateAnchor();
        Qt.callLater(() => column.forceActiveFocus());
    }

    anchor.edges: Edges.Bottom | Edges.Left
    anchor.gravity: Edges.Bottom | Edges.Right
    anchor.margins.top: 4
    anchor.adjustment: PopupAdjustment.All
    grabFocus: true
    color: "transparent"
    implicitWidth: column.width + 10
    implicitHeight: column.height + 10

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusButton + 2
        color: Theme.ground
        border.width: 1
        border.color: Theme.line
        Column {
            id: column
            x: 5
            y: 5
            // As wide as the longest one, but not silly.
            width: Math.min(360, Math.max(170, ...Array.from(children).map(child => child.wanted ?? 0)))
            Keys.onEscapePressed: menu.visible = false
            Repeater {
                model: menu.visible ? menu.items : []
                Item {
                    id: entry
                    required property var modelData
                    readonly property int wanted: name.implicitWidth + (modelData.icon ? Theme.icon + Theme.s2 : 0) + Theme.s3 * 2
                    width: column.width
                    height: modelData.line ? 9 : Theme.control
                    Hairline {
                        visible: entry.modelData.line ?? false
                        width: parent.width - 12
                        anchors.centerIn: parent
                    }
                    ListItem {
                        id: row
                        visible: !(entry.modelData.line ?? false)
                        anchors.fill: parent
                        icon: entry.modelData.icon ?? ""
                        title: entry.modelData.text ?? ""
                        marked: entry.modelData.marked ?? false
                        clickable: entry.modelData.enabled ?? true
                        opacity: clickable ? 1 : 0.5
                        onClicked: {
                            if (!clickable)
                                return;
                            menu.visible = false;
                            entry.modelData.run?.();
                        }
                    }
                    Label { id: name; visible: false; text: entry.modelData.text ?? "" }
                }
            }
        }
    }
}
