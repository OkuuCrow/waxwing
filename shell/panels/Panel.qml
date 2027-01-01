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
    // Next to a floating bar the panel floats too, with a gap in between.
    readonly property bool loose: Theme.barGap > 0
    readonly property int off: loose ? Theme.s2 : 0
    // The space we're allowed to use, so long panels scroll.
    readonly property int room: height - Theme.s4 - off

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
        y: window.atBottom ? window.height - height - window.off : window.off
        height: window.wanted ? body.height + 20 : 0
        Behavior on height {
            NumberAnimation {
                duration: window.wanted ? Theme.open : Theme.close
                easing.type: window.wanted ? Theme.curve : Easing.InCubic
                easing.overshoot: Theme.over * 0.7
            }
        }

        Shadow {
            visible: Config.v["look.shadow"] ?? true
            anchors.fill: body
            above: window.atBottom || window.loose
            below: !window.atBottom || window.loose
        }
        // When it bounces there would be a gap next to the bar for a moment.
        Rectangle {
            visible: !window.loose
            x: body.x
            width: body.width
            y: window.atBottom ? body.y + body.height - 1 : 0
            height: window.atBottom ? sheet.height - y : Math.max(0, body.y + 1)
            color: body.color
        }
        Rectangle {
            id: body
            x: 20
            width: window.panelWidth
            height: holder.childrenRect.height + Theme.s3 * 2
            y: window.atBottom ? 20 : sheet.height - height - 20
            color: Qt.alpha(Theme.plate, Config.v["look.panel_opacity"] ?? 1)
            border.width: Config.v["look.outline"] ? 1 : 0
            border.color: Theme.line
            // Square where it meets the bar, round at the other end.
            topLeftRadius: window.atBottom || window.loose ? Theme.radiusPanel : 0
            topRightRadius: window.atBottom || window.loose ? Theme.radiusPanel : 0
            bottomLeftRadius: window.atBottom && !window.loose ? 0 : Theme.radiusPanel
            bottomRightRadius: window.atBottom && !window.loose ? 0 : Theme.radiusPanel

            MouseArea { anchors.fill: parent }   // so clicks in here don't close it
            FocusScope {
                id: holder
                focus: true
                x: Theme.s3
                // What's inside comes a tiny bit later than the panel.
                property real arrived: window.wanted || Theme.still ? 1 : 0
                Behavior on arrived { NumberAnimation { duration: Theme.ms(window.wanted ? 380 : 120); easing.type: Easing.OutCubic } }
                y: Theme.s3 - (1 - arrived) * (window.atBottom ? -22 : 22)
                opacity: arrived
                width: parent.width - Theme.s3 * 2
                height: childrenRect.height
                Keys.onEscapePressed: Shell.panel = ""
            }
        }
    }
}
