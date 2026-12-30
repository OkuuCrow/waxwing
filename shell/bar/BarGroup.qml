// One group of widgets on the bar: left, center or right.

import QtQuick
import Quickshell
import qs.tokens
import qs.parts

Item {
    id: group
    property string name: ""
    property string output: ""
    property real limit: 100000
    readonly property var widgets: Config.forScreen(output, "bar." + name) ?? []
    width: row.width

    // Turns a name from the settings into a file.
    function fileFor(widget) {
        const files = {
            "menu": "MenuButton.qml", "workspaces": "Workspaces.qml", "strip": "StripWidget.qml", "window-title": "WindowTitle.qml",
            "pins": "Pins.qml", "system": "SystemReadings.qml", "tray": "Tray.qml", "privacy": "Privacy.qml", "status": "Status.qml",
            "clock": "Clock.qml", "media": "Media.qml", "layout": "KeyboardLayout.qml", "caffeine": "Caffeine.qml",
            "clipboard": "ClipboardButton.qml", "picker": "PickerButton.qml", "dnd": "DndButton.qml", "timer": "TimerWidget.qml",
            "space": "Space.qml", "notifications": "NotificationButton.qml", "nightlight": "NightlightButton.qml"
        };
        if (files[widget])
            return files[widget];
        if (widget.startsWith("script:"))
            return "ScriptWidget.qml";
        if (widget.startsWith("plugin:"))
            return "PluginWidget.qml";
        return "";
    }

    Row {
        id: row
        height: parent.height
        Repeater {
            model: ScriptModel { values: group.widgets }
            Loader {
                id: slot
                required property string modelData
                required property int index
                height: row.height
                source: group.fileFor(modelData)
                // Give the widget what it needs, if it asks for it.
                onLoaded: {
                    if ("output" in item)
                        item.output = Qt.binding(() => group.output);
                    if ("which" in item)
                        item.which = modelData.split(":").slice(1).join(":");
                    if ("limit" in item)
                        item.limit = Qt.binding(() => group.limit - slot.x);
                }
                EditHandle {
                    visible: Shell.editingBar && Shell.panel === ""
                    anchors.fill: parent
                    widget: slot.modelData
                    side: group.name
                    place: slot.index
                    output: group.output
                }
            }
        }
    }
}
