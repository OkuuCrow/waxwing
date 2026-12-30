// The title of the window you're using.

import QtQuick
import Quickshell
import qs.tokens
import qs.parts

BarButton {
    id: button
    property real limit: 400
    readonly property var here: {
        // Show the active window of this screen, even if another has focus.
        const space = Daemon.workspaces.find(w => w.output === output && w.is_active);
        return Daemon.windows.find(w => w.id === space?.active_window_id) ?? null;
    }
    readonly property string title: here?.title || Apps.name(here?.app_id)
    visible: here !== null
    tip: title
    onClicked: if (here) Daemon.niriDo("FocusWindow", { id: here.id })
    onRightClicked: menu.openAt(button)

    // Work out how many letters fit, then cut from the middle, because the
    // end of a title usually matters too.
    TextMetrics { id: letter; font: words.font; text: "abcdefghijklmnopqrstuvwxyz " }
    Label {
        id: words
        readonly property real most: Math.max(40, Math.min(button.limit - button.pad * 2, Config.v["bar.title_length"] ?? 280))
        anchors.verticalCenter: parent.verticalCenter
        font.pixelSize: Theme.textBar
        soft: true
        elide: Text.ElideNone
        text: Format.middle(button.title, Math.floor(most / (letter.advanceWidth / 27)))
    }
    Menu {
        id: menu
        items: {
            const w = button.here;
            if (!w)
                return [];
            return [
                { text: qsTr("Make a rule for this app..."), icon: "puzzle", run: () => Quickshell.execDetached({ command: ["waxwing", "settings", "Rules"], environment: { WAXWING_RULE_APP: w.app_id ?? "" } }) },
                { text: w.is_floating ? qsTr("Put back in the strip") : qsTr("Float"), icon: "window", run: () => Daemon.niriDo("ToggleWindowFloating", { id: w.id }) },
                { text: qsTr("Fullscreen"), icon: "monitor", run: () => Daemon.niriDo("FullscreenWindow", { id: w.id }) },
                { text: qsTr("Send to the scratchpad"), icon: "download", run: () => Daemon.ask("scratchpad.send", { id: w.id }) },
                { line: true },
                { text: qsTr("Close"), icon: "close", run: () => Daemon.niriDo("CloseWindow", { id: w.id }) }
            ];
        }
    }
}
