// A small preview after you take a screenshot. You can copy it, find it,
// edit it, delete it, or drag it straight into an app.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import qs.tokens
import qs.parts

PanelWindow {
    id: window
    property string path: ""
    property bool open: false
    property string where: ""
    property string editor: ""          // satty or swappy, if one is installed
    property string done: ""            // like "Copied"

    screen: Quickshell.screens.find(s => s.name === where) ?? Quickshell.screens[0]
    visible: open || card.opacity > 0
    color: "transparent"
    anchors { right: true; bottom: true }
    implicitWidth: card.width + Theme.s4 * 2
    implicitHeight: card.height + Theme.s4 * 2
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    WlrLayershell.namespace: "waxwing-screenshot"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Connections {
        target: Daemon
        function onHappened(name, data) {
            if (name !== "screenshot" || !data?.path)
                return;
            window.path = data.path;
            window.where = Shell.focusedScreen();
            window.done = "";
            find.running = true;
            window.open = true;
            clock.restart();
        }
    }
    Process {
        id: find
        command: ["sh", "-c", "command -v satty || command -v swappy"]
        stdout: StdioCollector { onStreamFinished: window.editor = text.trim() }
    }
    Timer {
        id: clock
        interval: 6000
        running: window.open && !hover.hovered && !drag.active
        onTriggered: window.open = false
    }

    function finish(words) {
        done = words;
        // Long enough to read it.
        soon.restart();
    }
    Timer {
        id: soon
        interval: 900
        onTriggered: window.open = false
    }
    function copy() {
        Quickshell.execDetached(["sh", "-c", 'wl-copy --type image/png < "$1"', "sh", path]);
        finish(qsTr("Copied."));
    }
    function edit() {
        const satty = editor.endsWith("satty");
        Quickshell.execDetached([editor, satty ? "--filename" : "-f", path]);
        open = false;
    }
    function remove() {
        // Into the trash if there is one.
        Quickshell.execDetached(["sh", "-c", 'gio trash -- "$1" 2>/dev/null || rm -- "$1"', "sh", path]);
        finish(qsTr("Deleted."));
    }

    Item {
        id: card
        x: Theme.s4
        y: Theme.s4 + Math.round((1 - opacity) * Theme.s2)
        width: Math.round(280 * Theme.scale)
        height: content.height + Theme.s2 * 2
        opacity: window.open ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: window.open ? Theme.open : Theme.close; easing.type: Easing.OutCubic } }

        Shadow { size: 12 }
        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusPanel
            color: Theme.ground
            border.width: 1
            border.color: Theme.line
        }

        Column {
            id: content
            x: Theme.s2
            y: Theme.s2
            width: parent.width - Theme.s2 * 2
            spacing: Theme.s1

            ClippingRectangle {
                width: parent.width
                height: Math.round(width * 0.58)
                radius: Theme.radiusButton
                color: Theme.raised
                Image {
                    id: picture
                    anchors.fill: parent
                    source: window.path ? Apps.fileUrl(window.path) : ""
                    sourceSize.width: width * 2
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    cache: false
                }
                // Drops as a file, so it works in chats, mail and file managers.
                Item {
                    Drag.active: drag.active
                    Drag.dragType: Drag.Automatic
                    Drag.mimeData: ({ "text/uri-list": Apps.fileUrl(window.path) + "\r\n" })
                    Drag.supportedActions: Qt.CopyAction
                    Drag.imageSource: picture.source
                    Drag.imageSourceSize: Qt.size(160, 90)
                    Drag.onDragStarted: console.log("DRAG started")
                    Drag.onDragFinished: action => { console.log("DRAG fin", action);
                        if (action !== Qt.IgnoreAction)
                            window.open = false;
                    }
                }
                DragHandler { id: drag; target: null; onActiveChanged: console.log("DRAG", active) }
                TapHandler {
                    onTapped: {
                        Daemon.ask("open", { path: window.path });
                        window.open = false;
                    }
                }
                HoverHandler { cursorShape: Qt.OpenHandCursor }
            }
            Item {
                width: parent.width
                height: Theme.control
                Label {
                    visible: window.done !== ""
                    anchors.centerIn: parent
                    text: window.done
                }
                Row {
                    visible: window.done === ""
                    anchors.horizontalCenter: parent.horizontalCenter
                    Btn { flat: true; text: qsTr("Copy"); onClicked: window.copy() }
                    Btn { flat: true; text: qsTr("Edit"); visible: window.editor !== ""; onClicked: window.edit() }
                    Btn {
                        flat: true
                        text: qsTr("Show in folder")
                        onClicked: {
                            Apps.showFile(window.path);
                            window.open = false;
                        }
                    }
                    Btn { flat: true; text: qsTr("Delete"); onClicked: window.remove() }
                }
            }
        }
        HoverHandler { id: hover }
    }
}
