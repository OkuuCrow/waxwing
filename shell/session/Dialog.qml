// A box in the middle of the screen, over everything else. The power menu,
// password prompts, the shortcut list and the first setup all use it.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.tokens
import qs.parts

PanelWindow {
    id: window
    property bool shown: false
    property bool dim: true             // darken what's behind it
    property bool clickAway: true       // clicking outside closes it
    property bool needsKeyboard: true   // keep every key for the dialog
    property int boxWidth: Math.round(320 * Theme.scale)
    property string title: ""           // only for screen readers
    default property alias content: holder.data
    // The most height the content can have, so long ones scroll.
    readonly property int room: height - Theme.s4 * 4 - padding * 2
    readonly property int padding: Theme.s4
    signal dismissed     // clicked outside, or Escape

    // Stay on the screen it opened on.
    property string where: ""
    onShownChanged: if (shown) where = Shell.focusedScreen()
    Component.onCompleted: where = Shell.focusedScreen()

    screen: Quickshell.screens.find(s => s.name === where) ?? Quickshell.screens[0]
    visible: shown || part > 0.01
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "waxwing-dialog"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: !shown ? WlrKeyboardFocus.None : needsKeyboard ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
    // When nothing is dimmed, clicks outside should reach what's there.
    mask: Region { item: window.dim ? everything : box }

    // How far it has opened, 0 to 1.
    property real part: 0
    Binding on part { value: window.shown ? 1 : 0 }
    Behavior on part {
        NumberAnimation {
            duration: window.shown ? Theme.open : Theme.close
            easing.type: window.shown ? Theme.curve : Easing.InCubic
            easing.overshoot: 1.4
        }
    }

    Rectangle {
        id: everything
        anchors.fill: parent
        color: window.dim ? Qt.rgba(0, 0, 0, 0.35 * Math.min(1, window.part)) : "transparent"
        MouseArea {
            anchors.fill: parent
            onClicked: if (window.clickAway) window.dismissed()
        }
    }

    Item {
        id: box
        width: Math.min(window.boxWidth, window.width - Theme.s4 * 2)
        height: holder.childrenRect.height + window.padding * 2
        x: Math.round((window.width - width) / 2)
        y: Math.round((window.height - height) / 2) + (1 - window.part) * Theme.s3
        opacity: Math.min(1, window.part)
        scale: Theme.playful ? 0.86 + window.part * 0.14 : 1

        Shadow {}
        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusPanel
            color: Theme.plate
            MouseArea { anchors.fill: parent }   // so clicks in here don't close it
        }
        FocusScope {
            id: holder
            focus: true
            x: window.padding
            y: window.padding
            width: parent.width - window.padding * 2
            height: childrenRect.height
            Accessible.role: Accessible.Dialog
            Accessible.name: window.title
            Keys.onEscapePressed: window.dismissed()
        }
    }
}
