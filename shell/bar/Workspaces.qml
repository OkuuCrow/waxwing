// The workspace switcher. Normally each workspace is a small candle: taller
// ones hold more windows, and the one you're on is lit. If you like, the flame
// flies over to the next candle when you switch.

import QtQuick
import Quickshell
import qs.tokens
import qs.parts

Item {
    id: root
    property string output: ""
    height: parent?.height ?? Theme.barHeight
    implicitWidth: row.width

    readonly property string style: Config.v["workspaces.style"] ?? "candles"
    readonly property var shown: Daemon.workspaces.filter(w => w.output === output || (Config.v["workspaces.show_others"] ?? false))

    // ---- The flying flame
    readonly property var hereId: shown.find(w => w.is_active && w.output === output)?.id ?? -1
    property var lastId: -1
    property var landing: -1          // the candle it's flying to
    onHereIdChanged: {
        const from = slotOf(lastId);
        lastId = hereId;
        const fly = style === "candles" && (Config.v["workspaces.fly"] ?? true) && Theme.flicker && Theme.playful;
        if (!fly || !from)
            return;
        // The new candle might not be there yet, so wait one moment.
        landing = hereId;
        flying.fromX = from.x + from.width / 2;
        Qt.callLater(takeOff);
    }
    function takeOff() {
        const to = slotOf(landing);
        if (!to || to.x + to.width / 2 === flying.fromX) {
            landing = -1;
            return;
        }
        flying.toX = to.x + to.width / 2;
        flight.restart();
    }
    function slotOf(id) {
        for (let i = 0; i < slots.count; i++) {
            const item = slots.itemAt(i);
            if (item && item.modelData === id)
                return item;
        }
        return null;
    }
    FlameShape {
        id: flying
        property real fromX: 0
        property real toX: 0
        property real part: 0
        visible: flight.running
        z: 3
        x: fromX + (toX - fromX) * part - width / 2
        // Up and down again, like something you throw.
        y: Math.round(root.height / 2) - 9 - Math.sin(part * Math.PI) * Math.min(8, root.height / 2 - 9)
        rotation: (toX > fromX ? -1 : 1) * 55 * Math.sin(part * Math.PI)
        NumberAnimation {
            id: flight
            target: flying
            property: "part"
            from: 0
            to: 1
            duration: Theme.ms(300)
            easing.type: Easing.InOutQuad
            onStopped: root.landing = -1
        }
    }

    Row {
        id: row
        height: parent.height
        leftPadding: Theme.s1
        rightPadding: Theme.s1
        StripMap {
            visible: root.style === "strip"
            active: visible
            output: root.output
            anchors.verticalCenter: parent.verticalCenter
        }

        Repeater {
            id: slots
            // Using the ids keeps the same candle on screen when its height changes.
            model: ScriptModel {
                values: root.style === "strip" ? [] : root.shown.map(w => w.id)
            }
            Rectangle {
                id: slot
                required property var modelData
                required property int index
                readonly property var space: root.shown.find(w => w.id === modelData) ?? ({})
                readonly property var windows: Daemon.windows.filter(w => w.workspace_id === modelData)
                readonly property bool here: space.is_active ?? false
                readonly property bool elsewhere: space.output !== root.output
                readonly property string label: space.name || String(space.idx ?? "")

                height: root.height
                radius: Theme.radiusButton
                width: content.item ? content.item.implicitWidth + 7 : 14
                color: mouse.containsMouse || drop.containsDrag ? Qt.alpha(Theme.raised, 0.7) : "transparent"
                Accessible.role: Accessible.PageTab
                Accessible.name: qsTr("Workspace %1, %2 windows").arg(label).arg(windows.length)
                Accessible.onPressAction: go()

                function go() {
                    Daemon.niriDo("FocusWorkspace", { reference: { Id: modelData } });
                }

                Loader {
                    id: content
                    anchors.fill: parent
                    sourceComponent: {
                        switch (root.style) {
                        case "numbers": return textStyle;
                        case "names": return textStyle;
                        case "dots": return dotStyle;
                        case "icons": return iconStyle;
                        case "berries": return berryStyle;
                        default: return candleStyle;
                        }
                    }
                }

                Component {
                    id: candleStyle
                    Item {
                        implicitWidth: 8
                        Candle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            // Stand on a line near the bottom of the bar.
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: Math.round((slot.height - 24) / 2)
                            fullness: slot.windows.length
                            lit: slot.here
                            waiting: root.landing === slot.modelData
                            hollow: slot.elsewhere
                            urgent: (slot.space.is_urgent ?? false) && !slot.here
                        }
                    }
                }
                Component {
                    id: berryStyle
                    Item {
                        implicitWidth: berries.width + 3
                        Berries {
                            id: berries
                            anchors.centerIn: parent
                            fullness: slot.windows.length
                            lit: slot.here
                            hollow: slot.elsewhere
                            urgent: slot.space.is_urgent ?? false
                        }
                    }
                }
                Component {
                    id: textStyle
                    Item {
                        implicitWidth: name.implicitWidth + 9
                        Label {
                            id: name
                            anchors.centerIn: parent
                            text: root.style === "names" ? slot.label : String(slot.space.idx ?? "")
                            font.pixelSize: Theme.textBar
                            soft: !slot.here
                            bold: slot.here
                            color: slot.space.is_urgent && !slot.here ? Theme.tail : slot.here ? Theme.ink : Theme.inkSoft
                            opacity: slot.windows.length === 0 && !slot.here ? 0.6 : 1
                        }
                        Rectangle {
                            visible: slot.here
                            anchors { bottom: parent.bottom; bottomMargin: 5; horizontalCenter: parent.horizontalCenter }
                            width: name.width
                            height: 2
                            color: Theme.tip
                        }
                    }
                }
                Component {
                    id: dotStyle
                    Item {
                        implicitWidth: slot.here ? 20 : 8
                        Behavior on implicitWidth { NumberAnimation { duration: Theme.open; easing.type: Theme.curve; easing.overshoot: 2 } }
                        Rectangle {
                            anchors.centerIn: parent
                            width: parent.implicitWidth - 1
                            height: 7
                            radius: 3.5
                            Behavior on color { ColorAnimation { duration: Theme.quick } }
                            color: slot.space.is_urgent && !slot.here ? Theme.tail : slot.here ? Theme.tip : slot.windows.length > 0 ? Theme.inkSoft : "transparent"
                            border.width: slot.windows.length === 0 && !slot.here ? 1 : 0
                            border.color: Theme.inkSoft
                        }
                    }
                }
                Component {
                    id: iconStyle
                    Item {
                        implicitWidth: Math.max(12, icons.implicitWidth + 6)
                        Row {
                            id: icons
                            anchors.centerIn: parent
                            spacing: 2
                            Repeater {
                                model: slot.windows.slice(0, 4)
                                AppIcon {
                                    required property var modelData
                                    appId: modelData.app_id ?? ""
                                    size: 16
                                    opacity: slot.here ? 1 : 0.6
                                }
                            }
                            Label {
                                visible: slot.windows.length === 0 || slot.windows.length > 4
                                text: slot.windows.length > 4 ? "+" + (slot.windows.length - 4) : String(slot.space.idx ?? "")
                                small: true
                                soft: true
                            }
                        }
                        Rectangle {
                            visible: slot.here
                            anchors { bottom: parent.bottom; bottomMargin: 2; left: parent.left; right: parent.right; margins: 3 }
                            height: 2
                            color: Theme.tip
                        }
                    }
                }

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    property real turned: 0
                    property real pressedAt: 0
                    property bool dragged: false
                    preventStealing: true
                    onPressed: event => {
                        pressedAt = event.x;
                        dragged = false;
                    }
                    onPositionChanged: event => {
                        // Drag a candle past its neighbour to swap them.
                        if (!pressed)
                            return;
                        const steps = Math.trunc((event.x - pressedAt) / slot.width);
                        if (steps !== 0) {
                            dragged = true;
                            const to = Math.max(1, (slot.space.idx ?? 1) + steps);
                            Daemon.niriDo("MoveWorkspaceToIndex", { index: to, reference: { Id: slot.modelData } });
                        }
                    }
                    onClicked: event => {
                        if (dragged)
                            return;
                        if (event.button === Qt.RightButton)
                            menu.openAt(slot);
                        else
                            slot.go();
                    }
                    onWheel: event => {
                        turned += event.angleDelta.y;
                        if (Math.abs(turned) >= 120) {
                            Daemon.niriDo(turned > 0 ? "FocusWorkspaceUp" : "FocusWorkspaceDown", {});
                            turned = 0;
                        }
                    }
                }
                // Drop an app icon from the bar here to send that window over.
                DropArea {
                    id: drop
                    anchors.fill: parent
                    keys: ["waxwing/app"]
                    onDropped: event => {
                        const windows = Apps.windowsOf(event.source.appId);
                        if (windows.length > 0)
                            Daemon.niriDo("MoveWindowToWorkspace", { window_id: windows[0].id, reference: { Id: slot.modelData }, focus: false });
                    }
                }
                Tooltip {
                    target: slot
                    show: mouse.containsMouse && !menu.visible
                    text: {
                        const names = slot.windows.map(w => Format.middle(w.title || w.app_id || "", 44));
                        return [slot.label].concat(names.length > 0 ? names : [qsTr("Empty")]).join("\n");
                    }
                }
                Menu {
                    id: menu
                    items: {
                        const id = slot.modelData;
                        const list = [
                            { text: qsTr("Name it..."), icon: "edit", run: () => rename.openAt(slot, slot.space.name ?? "", id) }
                        ];
                        if (slot.space.name)
                            list.push({ text: qsTr("Remove the name"), icon: "close", run: () => Daemon.niriDo("UnsetWorkspaceName", { reference: { Id: id } }) });
                        const others = Object.keys(Daemon.outputs).filter(name => name !== slot.space.output);
                        for (const name of others)
                            list.push({ text: qsTr("Move to %1").arg(name), icon: "monitor", run: () => Daemon.niriDo("MoveWorkspaceToMonitor", { output: name, reference: { Id: id } }) });
                        if (slot.windows.length > 0) {
                            list.push({ line: true });
                            for (const w of slot.windows.slice(0, 8))
                                list.push({ text: Format.middle(w.title || w.app_id || "", 38), icon: "window", run: () => Daemon.niriDo("FocusWindow", { id: w.id }) });
                        }
                        return list;
                    }
                }
            }
        }
    }
    RenamePopup { id: rename }
}
