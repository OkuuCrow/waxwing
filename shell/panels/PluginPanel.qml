// A panel that comes from a plugin.

import QtQuick
import qs.tokens
import qs.parts

Panel {
    id: panel
    name: plugin?.id ?? ""
    // Only one panel is open at a time, so this is the one we're for.
    property var plugin: null
    Component.onCompleted: plugin = Plugins.list.find(p => p.id === Shell.panel) ?? null

    Loader {
        id: loader
        width: parent.width
        source: panel.plugin ? "file://" + panel.plugin.main : ""
        // Plugins live outside our folder, so they can't import these.
        onLoaded: {
            if ("theme" in item)
                item.theme = Theme;
            if ("daemon" in item)
                item.daemon = Daemon;
        }
    }
    Empty {
        visible: loader.status === Loader.Error
        width: parent.width
        text: qsTr("This plugin has a mistake in it. The log file says where.")
    }
}
