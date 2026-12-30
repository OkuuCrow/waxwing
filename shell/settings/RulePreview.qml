// Shows the lines a rule adds to niri's settings.

import QtQuick
import qs.tokens
import qs.parts

Column {
    id: preview
    property var rule: ({})
    property bool open: false
    property string kdl: ""
    onRuleChanged: refresh()
    onOpenChanged: refresh()

    function refresh() {
        if (open)
            Daemon.ask("rules.preview", { rule: rule }, answer => preview.kdl = answer ?? "");
    }
    TextButton {
        text: preview.open ? qsTr("Hide what this writes") : qsTr("Show what this writes")
        onClicked: preview.open = !preview.open
    }
    Label {
        visible: preview.open
        width: parent.width
        topPadding: Theme.s2
        text: preview.kdl.trim() || qsTr("Nothing yet. Fill in the app or the title first.")
        mono: preview.kdl !== ""
        soft: preview.kdl === ""
        wrapMode: Text.WrapAnywhere
    }
}
