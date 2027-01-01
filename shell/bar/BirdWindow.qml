// The 3D bird on the bar has its own tiny window. When something on the bar
// moves, the whole bar gets drawn again, and then niri has to put all of it on
// the screen. With its own window only this small square is new each time.

import QtQuick
import Quickshell
import qs.parts

PopupWindow {
    id: window
    required property Item over         // it floats right on top of this
    property int size: 34
    property alias place: bird.place
    property alias pointed: bird.pointed
    property alias allowed: bird.allowed

    anchor.item: over
    anchor.rect.x: Math.round((over.width - size) / 2)
    anchor.rect.y: Math.round((over.height - size) / 2)
    anchor.rect.width: 1
    anchor.rect.height: 1
    anchor.edges: Edges.Top | Edges.Left
    anchor.gravity: Edges.Bottom | Edges.Right
    anchor.adjustment: PopupAdjustment.None
    implicitWidth: size
    implicitHeight: size
    visible: true
    color: "transparent"
    // Clicks go through to the button under it.
    mask: Region {}

    function spin() {
        bird.spin();
    }
    // A popup stays where it was when it opened. If something next to us on
    // the bar got wider, go after the button.
    property real wasAt: -1
    Timer {
        interval: 500
        repeat: true
        running: true
        onTriggered: {
            const at = window.over.mapToItem(null, 0, 0).x;
            if (at === window.wasAt)
                return;
            window.wasAt = at;
            window.anchor.updateAnchor();
        }
    }

    SpinningBird {
        id: bird
        size: window.size
        sheet: Config.v["look.spin_view"] ?? "whole"
    }
}
