// A tiny map of the workspace you're on. niri scrolls sideways forever, so
// this shows every column and marks the part you can see.

import QtQuick
import qs.tokens
import qs.parts

Item {
    id: map
    property string output: ""
    property bool active: true
    readonly property var space: active ? Daemon.workspaces.find(w => w.output === output && w.is_active) : null
    readonly property real screenWidth: Daemon.outputs[output]?.logical?.width ?? 1920

    // One entry per column: how wide it is, if it's focused, if it's visible.
    readonly property var columns: {
        if (!space)
            return [];
        const list = [];
        for (const w of Daemon.windows) {
            const place = w.layout.pos_in_scrolling_layout;
            if (w.workspace_id !== space.id || !place)
                continue;
            const old = list[place[0] - 1] ?? { width: 0, focused: false, visible: false, count: 0 };
            const x = w.layout.tile_pos_in_workspace_view?.[0];
            list[place[0] - 1] = {
                width: Math.max(old.width, w.layout.tile_size[0]),
                focused: old.focused || w.is_focused || w.id === space.active_window_id,
                visible: old.visible || (x !== undefined && x > -w.layout.tile_size[0] + 20 && x < screenWidth - 20),
                count: old.count + 1
            };
        }
        return list.filter(c => c);
    }
    readonly property real total: columns.reduce((sum, c) => sum + c.width, 0)
    // A full screen is 34 pixels wide, or less if there are a lot of columns.
    readonly property real zoom: Math.min(34 / screenWidth, 150 / Math.max(1, total))

    implicitHeight: 16
    implicitWidth: row.implicitWidth
    visible: columns.length > 0

    Row {
        id: row
        spacing: 2
        height: parent.height
        Repeater {
            model: map.columns
            Rectangle {
                required property var modelData
                required property int index
                width: Math.max(4, modelData.width * map.zoom)
                height: modelData.visible ? 14 : 8
                anchors.verticalCenter: parent.verticalCenter
                radius: 2
                color: modelData.focused ? Theme.ink : modelData.visible ? Theme.inkSoft : Theme.line
                Rectangle {
                    visible: parent.modelData.focused
                    anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
                    height: 3
                    radius: 1
                    color: Theme.tip
                }
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -1
                    onClicked: Daemon.niriDo("FocusColumn", { index: parent.index + 1 })
                }
            }
        }
    }
}
