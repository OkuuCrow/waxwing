// A smaller heading inside a page, with an optional line under it. If it
// belongs to one setting, that setting's mark and Reset go here.

import QtQuick
import qs.tokens
import qs.parts

Column {
    id: section
    property string title: ""
    property string help: ""
    property string setting: ""
    readonly property bool changed: setting !== "" && Pages.changed(setting)
    topPadding: Theme.s4
    bottomPadding: Theme.s1
    spacing: 2

    Connections {
        target: Pages
        function onPointedAt(key) {
            if (key === section.setting && key !== "")
                heading.pointOut();
        }
    }
    Line {
        id: heading
        width: parent.width
        title: section.title
        bold: true
        tight: true
        changed: section.changed
        onReset: Daemon.ask("reset", { key: section.setting })
    }
    Label {
        width: parent.width
        visible: text !== ""
        text: section.help
        soft: true
        wrapMode: Text.WordWrap
    }
}
