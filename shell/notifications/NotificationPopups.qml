// The notifications that pop up in a corner of the screen.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.tokens
import qs.parts

PanelWindow {
    id: window
    readonly property string corner: Config.v["notifications.corner"] ?? "top-right"
    readonly property bool atRight: corner.endsWith("right")
    readonly property bool atTop: corner.startsWith("top")
    readonly property var shown: NotificationStore.popups.slice(0, NotificationStore.mostPopups)
    readonly property bool replying: Array.from(column.children).some(child => child.replying ?? false)

    readonly property int wide: Math.round((Config.v["notifications.width"] ?? 360) * Theme.scale)
    // A new one makes the bird hop.
    property int before: 0
    onShownChanged: {
        if (shown.length > before) {
            Shell.hop();
            if (Config.v["sounds.notifications"] ?? true)
                Sounds.play(shown[0]?.kind === "app" ? "chirp" : "tick");
        }
        before = shown.length;
    }

    // Stays on the screen where the first one showed up.
    property string where: ""
    readonly property bool any: shown.length > 0
    onAnyChanged: if (any) where = Shell.focusedScreen()

    screen: Quickshell.screens.find(s => s.name === where) ?? Quickshell.screens[0]
    visible: any && !NotificationStore.panelOpen
    color: "transparent"
    anchors { top: true; bottom: true; left: !atRight; right: atRight }
    implicitWidth: window.wide + Theme.s4 * 2
    // Next to the bar, not under it, and never pushing windows around.
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    WlrLayershell.namespace: "waxwing-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    // Only takes the keyboard while you write a reply.
    WlrLayershell.keyboardFocus: replying ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    // Clicks next to the notifications go to what's behind them.
    mask: Region { item: column }

    Column {
        id: column
        width: window.wide
        x: Theme.s4
        y: window.atTop ? Theme.s3 : parent.height - height - Theme.s3
        spacing: Theme.s2
        Repeater {
            model: ScriptModel { values: (window.atTop ? window.shown : window.shown.slice().reverse()).map(one => one.key) }
            NotificationCard {
                required property string modelData
                width: column.width
                toRight: window.atRight
                // Keeps the last known one while it's going away.
                readonly property var found: NotificationStore.popups.find(one => one.key === modelData)
                onFoundChanged: if (found) entry = found
            }
        }
        move: Transition { NumberAnimation { properties: "y"; duration: Theme.open; easing.type: Theme.curve; easing.overshoot: 1 } }
    }
}
