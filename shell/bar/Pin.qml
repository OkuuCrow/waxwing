// One app icon. Click to open it, focus it, or go to its next window.

import QtQuick
import Quickshell
import qs.tokens
import qs.parts

BarButton {
    id: button
    property string appId: ""
    property bool pinned: false
    signal unpin
    signal pin
    signal moveTo(int steps)

    readonly property var entry: Apps.entry(appId)
    readonly property var open_: Apps.windowsOf(appId)
    readonly property bool focused: open_.some(w => w.is_focused)
    readonly property int size: Config.v["pins.icon_size"] ?? 20
    pad: 6
    // How close the pointer is: 1 is right on it, 0 is far away.
    property real near: 0
    // Jumps until the app's window shows up, or for a few seconds.
    property bool starting: false
    onOpen_Changed: starting = false
    Timer { interval: 5000; running: button.starting; onTriggered: button.starting = false }
    tip: open_.length === 1 ? open_[0].title || Apps.name(appId) : Apps.name(appId)

    onClicked: {
        starting = open_.length === 0 && !Theme.still;
        Apps.focusOrLaunch(appId);
    }
    onMiddleClicked: Apps.launch(entry)
    onRightClicked: menu.openAt(button)
    onScrolled: if (open_.length > 0) Apps.focusOrLaunch(appId)

    AppIcon {
        id: icon
        property string appId_: button.appId
        appId: button.appId
        size: button.size
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -2
        opacity: file.containsDrag ? 0.5 : 1
        transformOrigin: Item.Center
        scale: 1 + button.near * button.near * 0.42
        Behavior on scale { NumberAnimation { duration: Theme.ms(110) } }
        transform: Translate { id: lift }
        SequentialAnimation {
            loops: Animation.Infinite
            running: button.starting
            onStopped: lift.y = 0
            NumberAnimation { target: lift; property: "y"; to: -7; duration: Theme.ms(170); easing.type: Easing.OutQuad }
            NumberAnimation { target: lift; property: "y"; to: 0; duration: Theme.ms(170); easing.type: Easing.InQuad }
            PauseAnimation { duration: Theme.ms(120) }
        }
    }
    // A short line for each window, up to three.
    Row {
        spacing: 2
        anchors { horizontalCenter: icon.horizontalCenter; bottom: parent.bottom; bottomMargin: 3 }
        Repeater {
            model: Math.min(3, button.open_.length)
            Rectangle {
                width: button.open_.length > 1 ? 5 : button.focused ? 14 : 6
                height: 3
                radius: 1.5
                color: button.focused ? Theme.tip : Theme.inkSoft
                Behavior on width { NumberAnimation { duration: Theme.open; easing.type: Theme.curve; easing.overshoot: 2.5 } }
                Behavior on color { ColorAnimation { duration: Theme.quick } }
            }
        }
    }

    // Drag left or right to change the order. Drag onto a candle to send
    // the window to that workspace.
    DragHandler {
        id: drag
        target: null
        xAxis.enabled: true
        yAxis.enabled: false
        enabled: button.pinned
        onActiveChanged: {
            if (active)
                return;
            const steps = Math.round(lastX / button.width);
            if (steps !== 0)
                button.moveTo(steps);
        }
        property real lastX: 0
        onTranslationChanged: if (active) lastX = translation.x
    }
    transform: Translate { x: drag.active ? drag.translation.x : 0 }
    z: drag.active ? 2 : 0

    // Drop files here to open them with this app.
    DropArea {
        id: file
        anchors.fill: parent
        onEntered: event => event.accepted = event.hasUrls && button.entry !== null
        onDropped: event => {
            const files = event.urls.map(url => decodeURIComponent(url.toString().replace("file://", "")));
            // The command has the app's name first, then maybe %U for files.
            const command = Array.from(button.entry.command).filter(word => !word.startsWith("%"));
            Quickshell.execDetached(command.concat(files));
        }
    }

    Menu {
        id: menu
        items: {
            const list = [];
            for (const action of button.entry?.actions ?? [])
                list.push({ text: action.name, icon: "star", run: () => Apps.launch(button.entry, action) });
            if (button.entry)
                list.push({ text: qsTr("New window"), icon: "plus", run: () => Apps.launch(button.entry) });
            list.push(button.pinned
                ? { text: qsTr("Unpin"), icon: "unpin", run: () => button.unpin() }
                : { text: qsTr("Pin"), icon: "pin", run: () => button.pin() });
            if (button.open_.length > 0) {
                list.push({ line: true });
                for (const w of button.open_.slice(0, 6))
                    list.push({ text: Format.middle(w.title || Apps.name(w.app_id), 38), icon: "window", run: () => Daemon.niriDo("FocusWindow", { id: w.id }) });
                const spaces = Daemon.workspaces.filter(w => w.output === button.output);
                list.push({ line: true });
                for (const space of spaces.slice(0, 6))
                    list.push({ text: qsTr("Move to workspace %1").arg(space.name || space.idx), icon: "workspace", run: () => Daemon.niriDo("MoveWindowToWorkspace", { window_id: button.open_[0].id, reference: { Id: space.id }, focus: false }) });
                list.push({ text: button.open_.length === 1 ? qsTr("Close") : qsTr("Close all %1").arg(button.open_.length), icon: "close", run: () => button.open_.forEach(w => Daemon.niriDo("CloseWindow", { id: w.id })) });
            }
            return list;
        }
    }
}
