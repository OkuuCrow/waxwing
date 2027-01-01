// Puts everything of yours in one file, and gets it back.

import QtQuick
import Quickshell
import qs.tokens
import qs.parts

Column {
    id: page
    property string said: ""
    property bool bad: false
    property bool sure: false

    function say(words, wrong) {
        said = words;
        bad = wrong ?? false;
    }
    Section {
        width: parent.width
        topPadding: 0
        title: qsTr("Save a backup")
        help: qsTr("Your settings, notes, to-do list, looks, plugins, niri changes and calendars. It's a normal .tar.gz file.")
    }
    Row {
        width: parent.width
        spacing: Theme.s2
        Field {
            id: to
            width: Math.min(parent.width - save.width - Theme.s2, Math.round(420 * Theme.scale))
            text: "~/Documents/waxwing-" + Qt.formatDate(new Date(), "yyyy-MM-dd") + ".tar.gz"
            label: qsTr("File to save")
        }
        Btn {
            id: save
            text: qsTr("Save")
            onClicked: Daemon.ask("backup.save", { path: to.text }, (count, error) => page.say(error ?? qsTr("Saved %1 files in %2.").arg(count).arg(to.text), !!error))
        }
    }
    Section {
        width: parent.width
        topPadding: Theme.s4 * 1.5
        title: qsTr("Put one back")
        help: qsTr("What you have now is saved first. Only open backups you made yourself, because shortcuts and plugins in them can run commands.")
    }
    Row {
        width: parent.width
        spacing: Theme.s2
        Field {
            id: from
            width: Math.min(parent.width - restore.width - Theme.s2, Math.round(420 * Theme.scale))
            hint: "~/Documents/waxwing-2026-12-31.tar.gz"
            label: qsTr("Backup to open")
            onEdited: page.sure = false
        }
        Btn {
            id: restore
            danger: page.sure
            enabled: from.text.trim() !== ""
            text: page.sure ? qsTr("Yes, replace mine") : qsTr("Put it back")
            onClicked: {
                if (!page.sure) {
                    page.sure = true;
                    return;
                }
                page.sure = false;
                Daemon.ask("backup.restore", { path: from.text }, (answer, error) => page.say(error ?? qsTr("Put back %1 files. The old ones are in %2.").arg(answer.files).arg(answer.before), !!error));
            }
        }
    }
    Label {
        visible: text !== ""
        width: parent.width
        topPadding: Theme.s2
        text: page.said
        color: page.bad ? Theme.hot : Theme.inkSoft
        wrapMode: Text.WordWrap
    }
}
