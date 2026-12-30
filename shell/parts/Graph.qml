// A small line graph. values are newest last. full is what counts as full.

import QtQuick
import QtQuick.Shapes
import qs.tokens

Item {
    id: graph
    property var values: []
    property real full: 100
    property int count: 60
    property color color: Theme.inkSoft
    property bool filled: false

    // Turns the numbers into points, with the newest one on the right.
    function points(closed) {
        const list = [];
        const gap = width / Math.max(1, count - 1);
        const start = width - (values.length - 1) * gap;
        if (closed && values.length > 0)
            list.push(Qt.point(start, height));
        for (let i = 0; i < values.length; i++) {
            const part = Math.max(0, Math.min(1, (values[i] ?? 0) / Math.max(1, full)));
            list.push(Qt.point(start + i * gap, height - 1 - part * (height - 2)));
        }
        if (closed && values.length > 0)
            list.push(Qt.point(width, height));
        return list;
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillColor: graph.filled ? Qt.alpha(graph.color, 0.16) : "transparent"
            PathPolyline { path: graph.points(true) }
        }
        ShapePath {
            strokeWidth: 1.5
            strokeColor: graph.color
            fillColor: "transparent"
            joinStyle: ShapePath.RoundJoin
            PathPolyline { path: graph.points(false) }
        }
    }
}
