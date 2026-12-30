// A little explanation under a widget, after hovering for a moment.

import QtQuick
import Quickshell
import qs.tokens
import qs.parts

Scope {
    id: tooltip
    property string text: ""
    property bool show: false
    property Item target
    property bool ready: false
    onShowChanged: {
        if (show) {
            wait.restart();
        } else {
            wait.stop();
            ready = false;
        }
    }
    Timer { id: wait; interval: 500; onTriggered: tooltip.ready = true }

    // The window only exists while it's needed.
    LazyLoader {
        active: tooltip.ready && tooltip.show
        PopupWindow {
            visible: true
            anchor.item: tooltip.target
            anchor.edges: Edges.Bottom
            anchor.gravity: Edges.Bottom
            anchor.margins.top: 2
            anchor.margins.bottom: 2
            anchor.adjustment: PopupAdjustment.All
            color: "transparent"
            implicitWidth: Math.min(420, words.implicitWidth) + Theme.s3 * 2
            implicitHeight: words.implicitHeight + Theme.s2 * 2
            Rectangle {
                anchors.fill: parent
                radius: Theme.radiusButton
                color: Theme.raised
                Label {
                    id: words
                    anchors.centerIn: parent
                    width: Math.min(420, implicitWidth)
                    text: tooltip.text
                    small: true
                    wrapMode: Text.WordWrap
                    elide: Text.ElideNone
                }
            }
        }
    }
}
