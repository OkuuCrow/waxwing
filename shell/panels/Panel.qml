// The shape every panel shares: it hangs from the bar under the thing you
// clicked, slides out, and closes when you click somewhere else.
//
// The window covers the whole screen under the bar but is see-through. That's
// how it notices clicks outside.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.tokens
import qs.parts

PanelWindow {
    id: window
    property string name: ""
    property int panelWidth: 360
    default property alias content: holder.data
    readonly property bool wanted: Shell.panel === name
    // The space we're allowed to use, so long panels scroll.
    readonly property int room: height - Theme.s4

    signal opened

    screen: Quickshell.screens.find(s => s.name === Shell.panelScreen) ?? Quickshell.screens[0]
    visible: wanted || sheet.height > 1
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    WlrLayershell.namespace: "waxwing-panel"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: wanted ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    onWantedChanged: if (wanted) window.opened()
    Component.onCompleted: if (wanted) window.opened()

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: Shell.panel = ""
    }

    readonly property bool atBottom: Config.forScreen(Shell.panelScreen, "bar.edge") === "bottom"
    // The middle of the widget that was clicked, or the right side.
    readonly property real hangFrom: {
        const anchor = Shell.anchors[Shell.panelScreen + "/" + name];
        return anchor ? anchor.mapToItem(null, anchor.width / 2, 0).x : width - panelWidth / 2;
    }

    // This part grows to show the panel. The panel stays stuck to its moving
    // edge, so it looks like it's sliding out of the bar.
    Item {
        id: sheet
        clip: true
        width: window.panelWidth + 40
        x: Math.round(Math.max(-14, Math.min(window.width - width + 14, window.hangFrom - width / 2)))
        y: window.atBottom ? window.height - height : 0
        height: window.wanted ? body.height + 20 : 0
        Behavior on height {
            NumberAnimation {
                duration: window.wanted ? Theme.open : Theme.close
                easing.type: Easing.OutCubic
            }
        }

        Shadow {
            anchors.fill: body
            above: window.atBottom
            below: !window.atBottom
        }
        Rectangle {
            id: body
            x: 20
            width: window.panelWidth
            height: holder.childrenRect.height + Theme.s3 * 2
            y: window.atBottom ? 20 : sheet.height - height - 20
            color: Qt.alpha(Theme.ground, Config.v["look.panel_opacity"] ?? 1)
            // Square where it meets the bar, round at the other end.
            topLeftRadius: window.atBottom ? Theme.radiusPanel : 0
            topRightRadius: window.atBottom ? Theme.radiusPanel : 0
            bottomLeftRadius: window.atBottom ? 0 : Theme.radiusPanel
            bottomRightRadius: window.atBottom ? 0 : Theme.radiusPanel

            MouseArea { anchors.fill: parent }   // so clicks in here don't close it
            FocusScope {
                id: holder
                focus: true
                x: Theme.s3
                y: Theme.s3
                width: parent.width - Theme.s3 * 2
                height: childrenRect.height
                Keys.onEscapePressed: Shell.panel = ""
            }
        }
    }
}
