// Measures things on the screen. Drag to measure, Escape to leave.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.tokens
import qs.parts

Variants {
    model: Shell.ruler ? Quickshell.screens : []
    PanelWindow {
        id: window
        required property var modelData
        screen: modelData
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "waxwing-ruler"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.12) }
        MouseArea {
            id: mouse
            property point from: Qt.point(0, 0)
            property bool measured: false
            readonly property real across: Math.abs(mouseX - from.x)
            readonly property real down: Math.abs(mouseY - from.y)
            anchors.fill: parent
            focus: true
            hoverEnabled: true
            cursorShape: Qt.CrossCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            Keys.onEscapePressed: Shell.ruler = false
            onPressed: event => {
                if (event.button === Qt.RightButton) {
                    Shell.ruler = false;
                    return;
                }
                from = Qt.point(event.x, event.y);
                measured = true;
            }
            onReleased: box.keep()
        }
        // Two thin lines through the pointer help to line things up.
        Rectangle { visible: !mouse.pressed; x: mouse.mouseX; width: 1; height: parent.height; color: Theme.tip }
        Rectangle { visible: !mouse.pressed; y: mouse.mouseY; height: 1; width: parent.width; color: Theme.tip }
        Rectangle {
            id: box
            // After you let go, the box stays so you can read it.
            property rect kept: Qt.rect(0, 0, 0, 0)
            function keep() { kept = Qt.rect(x, y, width, height); }
            visible: mouse.measured
            x: mouse.pressed ? Math.min(mouse.from.x, mouse.mouseX) : kept.x
            y: mouse.pressed ? Math.min(mouse.from.y, mouse.mouseY) : kept.y
            width: mouse.pressed ? mouse.across : kept.width
            height: mouse.pressed ? mouse.down : kept.height
            color: Qt.alpha(Theme.tip, 0.15)
            border.width: 1
            border.color: Theme.tip
        }
        Rectangle {
            // Under the box, or over it when there's no room.
            x: Math.max(4, Math.min(window.width - width - 4, box.visible ? box.x + box.width / 2 - width / 2 : mouse.mouseX + 14))
            y: box.visible ? (box.y + box.height + height + 10 < window.height ? box.y + box.height + 8 : box.y - height - 8) : mouse.mouseY + 14
            width: words.width + Theme.s3 * 2
            height: Theme.control
            radius: Theme.radiusButton
            color: Theme.ground
            border.width: 1
            border.color: Theme.line
            Label {
                id: words
                anchors.centerIn: parent
                mono: true
                text: {
                    if (!box.visible)
                        return Math.round(mouse.mouseX) + ", " + Math.round(mouse.mouseY);
                    const size = Math.round(box.width) + " x " + Math.round(box.height);
                    // With scaling on, one of these is more than one real pixel.
                    const scale = Daemon.outputs[window.modelData.name]?.logical?.scale ?? 1;
                    return scale === 1 ? size : size + "  (" + Math.round(box.width * scale) + " x " + Math.round(box.height * scale) + " px)";
                }
            }
        }
    }
}
