// Quick notes. It's one plain text file, so you can open it with anything.
// It saves by itself.

import QtQuick
import Quickshell
import Quickshell.Io
import qs.tokens
import qs.parts

Panel {
    id: panel
    name: "notes"
    panelWidth: Math.round(360 * Theme.scale)
    readonly property string path: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/waxwing/notes.md"

    function save() {
        if (edit.text !== file.text())
            file.setText(edit.text);
    }
    onWantedChanged: if (!wanted) save()
    Component.onDestruction: save()
    onOpened: edit.forceActiveFocus()

    FileView {
        id: file
        path: panel.path
        blockLoading: true
        printErrors: false
        watchChanges: true
        // Somebody changed it in another program.
        onFileChanged: reload()
        onLoaded: if (edit.text !== text()) edit.text = text()
    }
    Timer {
        id: later
        interval: 700
        onTriggered: panel.save()
    }

    Column {
        width: parent.width
        spacing: Theme.s2
        Rectangle {
            width: parent.width
            height: Math.round(320 * Theme.scale)
            radius: Theme.radiusField
            color: Theme.dark ? Qt.darker(Theme.ground, 1.18) : Qt.lighter(Theme.ground, 1.04)
            border.width: 1
            border.color: edit.activeFocus ? Theme.inkSoft : Theme.line

            Flickable {
                id: scroll
                anchors.fill: parent
                anchors.margins: Theme.s2
                contentHeight: Math.max(edit.implicitHeight, height)
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                // Keeps the line you're typing on in view.
                function follow(line) {
                    if (contentY > line.y)
                        contentY = line.y;
                    else if (contentY + height < line.y + line.height)
                        contentY = line.y + line.height - height;
                }
                TextEdit {
                    id: edit
                    width: scroll.width
                    height: scroll.contentHeight
                    color: Theme.ink
                    selectionColor: Theme.tip
                    selectedTextColor: Theme.tipInk
                    font.family: Theme.font
                    font.pixelSize: Theme.textBody
                    wrapMode: TextEdit.Wrap
                    selectByMouse: true
                    Accessible.name: qsTr("Notes")
                    onCursorRectangleChanged: scroll.follow(cursorRectangle)
                    onTextChanged: later.restart()
                    Keys.onEscapePressed: Shell.panel = ""
                }
            }
            Label {
                visible: edit.text === ""
                x: Theme.s2
                y: Theme.s2
                soft: true
                text: qsTr("Milk, a phone number, that song...")
            }
        }
        Item {
            width: parent.width
            height: Theme.control
            Label {
                anchors { left: parent.left; right: open.left; verticalCenter: parent.verticalCenter }
                soft: true
                small: true
                text: qsTr("Saves by itself")
            }
            Btn {
                id: open
                anchors.right: parent.right
                flat: true
                text: qsTr("Open in an editor")
                onClicked: {
                    panel.save();
                    Shell.panel = "";
                    Daemon.ask("open", { path: panel.path });
                }
            }
        }
    }
}
