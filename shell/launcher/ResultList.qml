// The list of results. The chosen row stays in view.

import QtQuick
import Quickshell
import qs.tokens
import qs.parts

ListView {
    id: list
    required property var finder
    // Rows only follow the pointer after it has really moved. A list that
    // opens under a still pointer shouldn't change what's chosen.
    property bool pointerMoved: false
    signal chosen
    signal dragging(bool on)

    readonly property int rowHeight: Theme.control + Theme.s2
    readonly property int shown: Math.min(finder.rows.length, Config.v["launcher.max_results"] ?? 9)
    implicitHeight: shown * rowHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    interactive: contentHeight > height
    currentIndex: -1

    Connections {
        target: list.finder
        function onCurrentChanged() {
            list.positionViewAtIndex(list.finder.current, ListView.Contain);
        }
        function onTextChanged() {
            list.pointerMoved = false;
            list.positionViewAtBeginning();
        }
    }
    HoverHandler {
        property point last
        onPointChanged: {
            if (last.x !== 0 && (Math.abs(point.position.x - last.x) > 1 || Math.abs(point.position.y - last.y) > 1))
                list.pointerMoved = true;
            last = point.position;
        }
    }

    model: ScriptModel { values: list.finder.rows.map(row => row.key) }
    delegate: ResultRow {
        required property string modelData
        required property int index
        width: list.width
        row: list.finder.byKey[modelData] ?? ({})
        selected: index === list.finder.current
        onHoveredChanged: if (hovered && list.pointerMoved) list.finder.current = index
        onClicked: {
            list.finder.current = index;
            list.chosen();
        }
        onRightClicked: {
            list.finder.current = index;
            list.finder.openActions();
        }
        onDragging: on => list.dragging(on)
    }
}
