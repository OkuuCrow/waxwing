// Loads a bar widget from a plugin. See docs/plugins.md.

import QtQuick
import qs.tokens
import qs.parts

Loader {
    id: loader
    property string which: ""
    property string output: ""
    height: parent?.height ?? Theme.barHeight
    readonly property bool safe: Plugins.safeMode
    source: {
        const plugin = Plugins.list.find(p => p.id === which && p.on && p.kind === "bar");
        return plugin && !safe ? "file://" + plugin.main : "";
    }
    onStatusChanged: {
        // A broken plugin shouldn't take the bar with it. Switch it off.
        if (status === Loader.Error) {
            Daemon.happened("error", { text: qsTr("The plugin %1 has a mistake in it, so it's switched off.").arg(which) });
            Plugins.turnOff(which);
        }
    }
    // Plugins live outside our folder, so they can't import Theme themselves.
    onLoaded: {
        if ("output" in item)
            item.output = output;
        if ("theme" in item)
            item.theme = Theme;
        if ("daemon" in item)
            item.daemon = Daemon;
    }
}
