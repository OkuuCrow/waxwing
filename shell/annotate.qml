//@ pragma AppId waxwing-annotate
//@ pragma UseQApplication
//@ pragma DropExpensiveFonts
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_WAYLAND_DISABLE_WINDOWDECORATION=1

// Draws on a screenshot: arrows, boxes, lines, text, hiding parts, cropping.
// Start it with "waxwing annotate picture.png". The drawing part is in
// annotate/Board.qml.

import QtQuick
import Quickshell
import qs.tokens
import qs.parts
import qs.annotate

ShellRoot {
    Fonts {}
    FloatingWindow {
        id: window
        readonly property string path: Quickshell.env("WAXWING_PICTURE") || ""
        title: qsTr("Edit screenshot")
        implicitWidth: 1100
        implicitHeight: 720
        minimumSize: Qt.size(640, 420)
        color: Theme.ground
        onClosed: Qt.quit()

        Board {
            id: board
            anchors { top: tools.bottom; left: parent.left; right: parent.right; bottom: parent.bottom; margins: Theme.s3; topMargin: 0 }
            path: window.path
            focus: true
        }

        Item {
            id: tools
            width: parent.width
            height: Theme.control + Theme.s3 * 2
            Row {
                anchors { left: parent.left; leftMargin: Theme.s3; verticalCenter: parent.verticalCenter }
                spacing: Theme.s1
                Repeater {
                    model: [
                        { tool: "arrow", icon: "arrow", name: qsTr("Arrow"), key: "A" },
                        { tool: "box", icon: "square", name: qsTr("Box"), key: "B" },
                        { tool: "pen", icon: "pen", name: qsTr("Pen"), key: "P" },
                        { tool: "text", icon: "text", name: qsTr("Text"), key: "T" },
                        { tool: "hide", icon: "blur", name: qsTr("Hide"), key: "H" },
                        { tool: "crop", icon: "crop", name: qsTr("Crop"), key: "C" }
                    ]
                    Btn {
                        required property var modelData
                        readonly property bool on: board.tool === modelData.tool
                        icon: modelData.icon
                        text: modelData.name
                        flat: true
                        contentColor: on ? Theme.ink : Theme.inkSoft
                        onClicked: board.tool = modelData.tool
                        Shortcut { sequence: modelData.key; enabled: !board.writing; onActivated: board.tool = modelData.tool }
                        Rectangle {
                            visible: parent.on
                            anchors { bottom: parent.bottom; left: parent.left; right: parent.right; leftMargin: Theme.s2; rightMargin: Theme.s2 }
                            height: 2
                            color: Theme.tip
                        }
                    }
                }
                Item { width: Theme.s3; height: 1 }
                Repeater {
                    model: board.colours
                    Rectangle {
                        required property string modelData
                        width: Math.round(20 * Theme.scale)
                        height: width
                        radius: Theme.radiusField
                        anchors.verticalCenter: parent.verticalCenter
                        color: modelData
                        border.width: board.colour === modelData ? 2 : 1
                        border.color: board.colour === modelData ? Theme.ink : Theme.line
                        activeFocusOnTab: true
                        Accessible.role: Accessible.RadioButton
                        Accessible.name: modelData
                        Keys.onReturnPressed: board.colour = modelData
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: board.colour = parent.modelData }
                    }
                }
                Item { width: Theme.s2; height: 1 }
                Slider {
                    width: Math.round(90 * Theme.scale)
                    anchors.verticalCenter: parent.verticalCenter
                    label: qsTr("Thickness")
                    from: 2
                    to: 16
                    value: board.thickness
                    onMoved: value => board.thickness = value
                }
            }
            Row {
                anchors { right: parent.right; rightMargin: Theme.s3; verticalCenter: parent.verticalCenter }
                spacing: Theme.s1
                Label { text: board.message; soft: true; anchors.verticalCenter: parent.verticalCenter; rightPadding: Theme.s2 }
                IconButton { icon: "undo"; label: qsTr("Undo"); enabled: board.canUndo; onClicked: board.undo() }
                Btn { flat: true; icon: "copy"; text: qsTr("Copy"); onClicked: board.copy() }
                Btn { primary: true; text: qsTr("Save"); onClicked: board.save() }
            }
        }
        Shortcut { sequence: "Ctrl+Z"; onActivated: board.undo() }
        Shortcut { sequence: "Ctrl+C"; enabled: !board.writing; onActivated: board.copy() }
        Shortcut { sequence: "Ctrl+S"; onActivated: board.save() }
        Shortcut { sequence: "Escape"; enabled: !board.writing; onActivated: Qt.quit() }
    }
}
