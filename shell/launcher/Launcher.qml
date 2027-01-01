// The launcher: one box to type in and a list. It has three modes: "all",
// "clipboard" and "emoji".
//
// In niri's overview a small version waits at the top, and niri sends it
// whatever you type (from niri 26.12 on).

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.tokens
import qs.parts

PanelWindow {
    id: window

    readonly property bool open: Shell.launcher !== ""
    // Older versions of niri can't send typing here, so don't show it then.
    readonly property bool canPeek: (Daemon.hello.niri?.[0] ?? 0) * 100 + (Daemon.hello.niri?.[1] ?? 0) >= 2612
    readonly property bool peeking: canPeek && Daemon.niri.overview && !open && Shell.panel === ""
    readonly property bool slim: peeking && box.text === ""
    // Stays the same while it fades away.
    property string mode: "all"
    property string where: ""
    property bool dragging: false

    screen: Quickshell.screens.find(s => s.name === (peeking ? Shell.focusedScreen() : where)) ?? Quickshell.screens[0]
    visible: open || peeking || sheet.opacity > 0
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "waxwing-launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    // niri gives focus to a new surface that asks for "on demand", so in the
    // overview it starts with none and asks a moment later.
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : peeking && settled ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    property bool settled: false
    Timer {
        id: settle
        interval: 60
        onTriggered: {
            window.settled = true;
            window.getReady();
        }
    }
    // Gives the keyboard back to the overview, and gets ready for the next key.
    function letGo() {
        settled = false;
        settle.restart();
    }
    onPeekingChanged: {
        settled = false;
        if (peeking) {
            mode = "all";
            begin();
            settle.restart();
        }
    }
    onScreenChanged: if (peeking) letGo()
    // Qt throws away keys that come before it knows it has the keyboard, and
    // niri sends the first letter right away. So act like we have it already.
    function getReady() {
        if (peeking && !box.activeFocus) {
            box.Window.contentItem.focus = true;
            box.forceActiveFocus();
        }
    }

    // Only the box catches clicks in the overview or while dragging.
    // Otherwise the whole screen does, so clicking outside closes it.
    mask: peeking || dragging || !open ? onlyBox : null
    Region { id: onlyBox; item: sheet }

    Connections {
        target: Shell
        function onLauncherChanged() {
            if (Shell.launcher === "")
                return;
            window.where = Shell.focusedScreen();
            window.mode = Shell.launcher;
            window.begin();
        }
    }

    function begin() {
        box.text = "";
        dragging = false;
        if (mode === "all") {
            found.start();
            Qt.callLater(() => list.enter());
        }
        box.forceActiveFocus();
    }

    function close() {
        Shell.launcher = "";
        if (Daemon.niri.overview)
            Daemon.niriDo("CloseOverview", {});
    }

    // Closes first, then does it. Some things need the screen to be clear.
    property var waiting: null
    Timer {
        id: soon
        interval: Theme.close + 120
        onTriggered: window.waiting?.()
    }
    function choose(onNewWorkspace) {
        const row = found.row;
        if (!row)
            return;
        close();
        if (row.after) {
            waiting = row.run;
            soon.restart();
        } else if (onNewWorkspace && row.key.startsWith("window:")) {
            found.moveToNewWorkspace(parseInt(row.key.slice(7)));
        } else if (onNewWorkspace) {
            found.onNewWorkspace(row.run);
        } else {
            row.run();
        }
    }

    function stepBack() {
        if (found.actionsOf) {
            found.closeActions();
            box.text = "";
        } else if (box.text !== "") {
            box.text = "";
        } else {
            close();
        }
    }

    Finder { id: found }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: Shell.launcher = ""
    }

    Item {
        id: sheet
        readonly property int restingY: window.peeking ? Theme.barHeight + Theme.barGap + Theme.s3 : Math.round(place === "bottom" ? window.height - height - Theme.barHeight - Theme.barGap - Theme.s4
            : Math.max(Theme.barHeight + Theme.barGap + Theme.s4, place === "top" ? 0 : place === "middle" ? (window.height - most) / 2 : window.height * 0.17))
        // As tall as it gets, so the box stays put while the list changes.
        readonly property int most: Theme.textHeading * 2.8 + (Config.v["launcher.max_results"] ?? 9) * (Theme.control + Theme.s2)
        width: Math.min(Math.round((window.slim ? 340 : Config.v["launcher.width"] ?? 620) * Theme.scale), window.width - Theme.s4 * 2)
        readonly property string place: Config.v["launcher.place"] ?? "upper"
        height: column.height
        x: Math.round((window.width - width) / 2)
        // Jumps up from a bit smaller as it appears.
        readonly property bool up: window.open || window.peeking
        y: restingY - Math.round((1 - part) * (place === "bottom" ? -26 : 26))
        property real part: up ? 1 : 0
        Behavior on part { NumberAnimation { duration: sheet.up ? Theme.open : Theme.close; easing.type: sheet.up ? Theme.curve : Easing.InCubic; easing.overshoot: 1.7 } }
        scale: Theme.playful ? 0.93 + part * 0.07 : 1
        opacity: up ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: sheet.up ? Theme.quick : Theme.close } }
        // The box follows the list as it gets longer or shorter.
        Behavior on height { enabled: sheet.up && sheet.opacity === 1; NumberAnimation { duration: Theme.quick; easing.type: Easing.OutCubic } }

        Shadow { visible: Config.v["look.shadow"] ?? true }
        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusPanel
            border.width: Config.v["look.outline"] ? 1 : 0
            border.color: Theme.line
            color: Qt.alpha(Theme.plate, Config.v["look.panel_opacity"] ?? 1)
            MouseArea { anchors.fill: parent }   // so clicks in here don't close it
        }

        Column {
            id: column
            width: parent.width

            // ---- The box
            Item {
                width: parent.width
                height: window.slim ? Theme.control + Theme.s2 : Math.round(Theme.textHeading * 2.8)
                Icon {
                    id: glass
                    x: Theme.s3 + 2
                    anchors.verticalCenter: parent.verticalCenter
                    name: found.actionsOf ? "chevron-right" : window.mode === "clipboard" ? "clipboard" : window.mode === "emoji" ? "emoji" : "search"
                    color: Theme.lively === 0 ? Theme.inkSoft : Theme.tip
                }
                TextInput {
                    id: box
                    anchors { left: glass.right; leftMargin: Theme.s3; right: parent.right; rightMargin: Theme.s3; verticalCenter: parent.verticalCenter }
                    focus: true
                    clip: true
                    color: Theme.ink
                    selectionColor: Theme.tip
                    selectedTextColor: Theme.tipInk
                    font.family: Theme.font
                    font.pixelSize: window.slim ? Theme.textBody : Theme.textHeading
                    selectByMouse: true
                    Accessible.role: Accessible.EditableText
                    Accessible.name: hint.text
                    onTextChanged: {
                        if (window.mode === "all")
                            found.text = text;
                        // An empty box in the overview gives the keyboard back.
                        if (text === "" && window.peeking && !found.actionsOf)
                            window.letGo();
                    }
                    Label {
                        id: hint
                        anchors.fill: parent
                        visible: box.text === "" && !box.preeditText
                        soft: true
                        font.pixelSize: box.font.pixelSize
                        text: {
                            if (found.actionsOf)
                                return found.actionsOf.title;
                            if (window.mode === "clipboard")
                                return qsTr("Search what you copied");
                            if (window.mode === "emoji")
                                return qsTr("Search emoji");
                            return window.slim ? qsTr("Type to search") : qsTr("Search apps, files and more");
                        }
                    }

                    onActiveFocusChanged: if (!activeFocus) Qt.callLater(window.getReady)
                    Keys.onPressed: event => {
                        event.accepted = true;
                        if (event.key === Qt.Key_Escape)
                            window.stepBack();
                        else if (window.mode === "clipboard")
                            event.accepted = clips.item?.press(event, box) ?? false;
                        else if (window.mode === "emoji")
                            event.accepted = emoji.item?.press(event) ?? false;
                        else
                            event.accepted = window.press(event);
                    }
                }
            }

            // ---- What's under it
            Hairline {
                visible: !window.slim
                width: parent.width
            }
            Item {
                visible: !window.slim
                width: parent.width
                height: visible ? (window.mode === "clipboard" ? clips.height : window.mode === "emoji" ? emoji.height : results.height) + Theme.s2 * 2 : 0

                Column {
                    id: results
                    visible: window.mode === "all"
                    x: Theme.s2
                    y: Theme.s2
                    width: parent.width - Theme.s2 * 2
                    ResultList {
                        id: list
                        width: parent.width
                        height: implicitHeight
                        finder: found
                        onChosen: window.choose(false)
                        onDragging: on => {
                            window.dragging = on;
                            if (!on)
                                Shell.launcher = "";
                        }
                    }
                    Empty {
                        visible: found.rows.length === 0 && !found.looking
                        width: parent.width
                        text: qsTr("Nothing found.")
                    }
                }
                // These only exist while they're needed.
                Loader {
                    id: clips
                    active: window.mode === "clipboard" && window.visible
                    x: Theme.s2
                    y: Theme.s2
                    width: parent.width - Theme.s2 * 2
                    sourceComponent: ClipboardList {
                        text: box.text
                        onDone: window.close()
                    }
                }
                Loader {
                    id: emoji
                    active: window.mode === "emoji" && window.visible
                    x: Theme.s2
                    y: Theme.s2
                    width: parent.width - Theme.s2 * 2
                    sourceComponent: EmojiGrid {
                        text: box.text
                        onDone: window.close()
                    }
                }
            }
        }
    }

    // Keys in the "all" mode. Answers true if the key was used.
    function press(event) {
        const page = Config.v["launcher.max_results"] ?? 9;
        switch (event.key) {
        case Qt.Key_Down: found.move(1); return true;
        case Qt.Key_Up: found.move(-1); return true;
        case Qt.Key_PageDown: found.move(page); return true;
        case Qt.Key_PageUp: found.move(-page); return true;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            choose(event.modifiers & Qt.ControlModifier);
            return true;
        case Qt.Key_Tab:
            if (found.openActions())
                box.text = "";
            return true;
        case Qt.Key_Backtab:
            if (found.actionsOf)
                found.closeActions();
            return true;
        case Qt.Key_Backspace:
            // Backspace in an empty box goes back to the results.
            if (found.actionsOf && box.text === "") {
                found.closeActions();
                return true;
            }
            return false;
        }
        return false;
    }
}
