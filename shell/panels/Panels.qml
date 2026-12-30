// Loads each panel the first time it's opened, and lets go of it a minute
// after it closes, so panels you don't use don't take up memory.

import QtQuick
import Quickshell
import qs.parts

Scope {
    // Plugins can add their own panels, named after their id.
    readonly property var pluginPanels: Plugins.safeMode ? [] : Plugins.list
        .filter(plugin => plugin.kind === "panel" && Plugins.enabled.includes(plugin.id))
        .map(plugin => ({ name: plugin.id, file: "PluginPanel.qml" }))

    Variants {
        model: [
            { name: "calendar", file: "CalendarPanel.qml" },
            { name: "system", file: "SystemPanel.qml" },
            { name: "quick", file: "QuickPanel.qml" },
            { name: "notifications", file: "NotificationPanel.qml" },
            { name: "wallpaper", file: "WallpaperPanel.qml" },
            { name: "tray", file: "TrayPanel.qml" },
            { name: "media", file: "MediaPanel.qml" }
        ].concat(pluginPanels)
        Scope {
            id: slot
            required property var modelData
            readonly property bool wanted: Shell.panel === modelData.name
            onWantedChanged: {
                if (wanted) {
                    unload.stop();
                    loader.active = true;
                } else {
                    unload.restart();
                }
            }
            LazyLoader {
                id: loader
                source: slot.modelData.file
            }
            Timer {
                id: unload
                interval: 60000
                onTriggered: loader.active = false
            }
        }
    }
}
