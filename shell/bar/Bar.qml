// The bar. One solid strip on the edge of each screen, with three groups of
// widgets. Which widgets go where comes from the settings.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.tokens
import qs.parts

PanelWindow {
    id: bar
    required property var modelData
    screen: modelData
    readonly property string output: modelData.name
    readonly property bool atBottom: Config.forScreen(output, "bar.edge") === "bottom"
    readonly property bool hides: Config.forScreen(output, "bar.auto_hide") ?? false
    // An open panel or the pointer keeps it out.
    readonly property bool out: !hides || hover.hovered || (Shell.panel !== "" && Shell.panelScreen === output) || Shell.editingBar || Daemon.niri.overview

    color: "transparent"
    anchors { left: true; right: true; top: !atBottom; bottom: atBottom }
    implicitHeight: Theme.barHeight
    exclusiveZone: hides ? 0 : Theme.barHeight
    margins.top: atBottom || out ? 0 : 1 - Theme.barHeight
    margins.bottom: !atBottom || out ? 0 : 1 - Theme.barHeight
    WlrLayershell.namespace: "waxwing-bar"
    WlrLayershell.layer: WlrLayer.Top
    // niri gives focus to new surfaces that ask for it, which would steal it
    // from your window. So start with none and turn it on a moment later.
    property bool settled: false
    Timer { interval: 600; running: true; onTriggered: bar.settled = true }
    WlrLayershell.keyboardFocus: settled ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    Behavior on margins.top { NumberAnimation { duration: Theme.close; easing.type: Easing.OutCubic } }
    Behavior on margins.bottom { NumberAnimation { duration: Theme.close; easing.type: Easing.OutCubic } }

    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Theme.ground, Config.v["look.panel_opacity"] ?? 1)
        HoverHandler { id: hover }

        // Scrolling on an empty part of the bar changes workspace.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.RightButton
            property real turned: 0
            onWheel: event => {
                if (!(Config.v["workspaces.scroll"] ?? true))
                    return;
                // Touchpads send lots of tiny steps, so add them up first.
                turned += event.angleDelta.y || event.angleDelta.x;
                if (Math.abs(turned) >= 120) {
                    Daemon.niriDo(turned > 0 ? "FocusWorkspaceUp" : "FocusWorkspaceDown", {});
                    turned = 0;
                }
            }
            onClicked: event => {
                spot.x = event.x;
                barMenu.openAt(spot);
            }
            Item { id: spot; width: 1; height: parent.height }
        }
        Menu {
            id: barMenu
            items: [
                { text: qsTr("Move things around"), icon: "edit", run: () => Shell.editingBar = !Shell.editingBar },
                { text: qsTr("Change wallpaper"), icon: "image", run: () => Shell.toggle("wallpaper", bar.output) },
                { text: qsTr("Settings"), icon: "settings", run: () => Quickshell.execDetached(["waxwing", "settings"]) }
            ]
        }

        BarGroup {
            id: left
            name: "left"
            output: bar.output
            anchors { left: parent.left; leftMargin: Theme.s1; top: parent.top; bottom: parent.bottom }
            // Don't run into the middle group.
            limit: center.x - Theme.s3
        }
        BarGroup {
            id: center
            name: "center"
            output: bar.output
            anchors { top: parent.top; bottom: parent.bottom }
            // In the middle of the screen, unless the right side needs the room.
            x: Math.round(Math.max(Theme.s3, Math.min((parent.width - width) / 2, right.x - width - Theme.s3)))
        }
        BarGroup {
            id: right
            name: "right"
            output: bar.output
            anchors { right: parent.right; rightMargin: Theme.s1; top: parent.top; bottom: parent.bottom }
        }
    }
}
