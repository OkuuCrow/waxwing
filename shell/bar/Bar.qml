// The bar, on the edge of each screen, with three groups of widgets. It can
// be a strip with wax running down from it, plain, floating, or three islands. Which widgets go where comes from the settings.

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

    readonly property int gap: Theme.barGap
    readonly property int thick: Theme.barHeight + gap
    // The drops hang over your windows a bit. Clicks go through them.
    readonly property int overhang: Config.v["bar.drips"] && Theme.barStyle === "plain" ? Config.v["bar.drip"] ?? 18 : 0
    readonly property color plate: Qt.alpha(Theme.plate, Math.min(Config.v["bar.opacity"] ?? 1, Config.v["look.panel_opacity"] ?? 1))

    color: "transparent"
    anchors { left: true; right: true; top: !atBottom; bottom: atBottom }
    implicitHeight: thick + overhang
    exclusiveZone: hides ? 0 : thick
    margins.top: atBottom || out ? 0 : 1 - thick - overhang
    margins.bottom: !atBottom || out ? 0 : 1 - thick - overhang
    mask: Region { item: strip; y: bar.atBottom ? strip.y : 0; height: bar.thick; width: bar.width; x: 0 }
    WlrLayershell.namespace: "waxwing-bar"
    WlrLayershell.layer: WlrLayer.Top
    // niri gives focus to new surfaces that ask for it, which would steal it
    // from your window. So start with none and turn it on a moment later.
    property bool settled: false
    Timer { interval: 600; running: true; onTriggered: bar.settled = true }
    WlrLayershell.keyboardFocus: settled ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    Behavior on margins.top { NumberAnimation { duration: Theme.open; easing.type: Theme.curve; easing.overshoot: 0.8 } }
    Behavior on margins.bottom { NumberAnimation { duration: Theme.open; easing.type: Theme.curve; easing.overshoot: 0.8 } }

    Loader {
        active: bar.overhang > 0
        width: parent.width
        height: bar.overhang
        y: bar.atBottom ? 0 : bar.thick
        sourceComponent: Drips {
            seedText: bar.output
            coloured: (Config.v["bar.wax"] ?? "accent") === "accent"
            color: coloured ? Theme.tip : bar.plate
            upwards: bar.atBottom
        }
    }
    Rectangle {
        id: strip
        x: bar.gap
        y: bar.atBottom ? bar.overhang : bar.gap
        width: parent.width - bar.gap * 2
        height: Theme.barHeight
        radius: Theme.barStyle === "floating" ? Math.min(height / 2, Theme.radiusPanel) : 0
        color: Theme.barStyle === "islands" ? "transparent" : bar.plate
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
            anchors { left: parent.left; leftMargin: bar.gap > 0 ? 0 : Theme.s1; top: parent.top; bottom: parent.bottom }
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
            anchors { right: parent.right; rightMargin: bar.gap > 0 ? 0 : Theme.s1; top: parent.top; bottom: parent.bottom }
        }
    }
}
