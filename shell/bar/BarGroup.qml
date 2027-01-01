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
    readonly property bool island: Theme.barStyle === "islands"
    width: row.width > 0 ? row.width + row.x * 2 : 0
    Behavior on width { enabled: group.island; NumberAnimation { duration: Theme.open; easing.type: Theme.curve } }

    Rectangle {
        visible: group.island && group.width > 0
        anchors.fill: parent
        radius: Math.min(height / 2, Theme.radiusPanel)
        color: Qt.alpha(Theme.plate, Config.v["bar.opacity"] ?? 1)
    }

    // Turns a name from the settings into a file.
    function fileFor(widget) {
        const files = {
            "menu": "MenuButton.qml", "workspaces": "Workspaces.qml", "strip": "StripWidget.qml", "window-title": "WindowTitle.qml",
            "pins": "Pins.qml", "system": "SystemReadings.qml", "tray": "Tray.qml", "privacy": "Privacy.qml", "status": "Status.qml",
            "clock": "Clock.qml", "media": "Media.qml", "layout": "KeyboardLayout.qml", "caffeine": "Caffeine.qml",
            "clipboard": "ClipboardButton.qml", "picker": "PickerButton.qml", "dnd": "DndButton.qml", "timer": "TimerWidget.qml",
            "space": "Space.qml", "notifications": "NotificationButton.qml", "nightlight": "NightlightButton.qml",
            "capture": "CaptureButton.qml", "notes": "NotesButton.qml", "updates": "UpdatesButton.qml", "drives": "DrivesButton.qml",
            "phone": "PhoneButton.qml", "arrangements": "ArrangementsButton.qml", "screentime": "ScreenTimeButton.qml",
            "game": "GameButton.qml", "keyboard": "OnScreenKeyboard.qml",
            "todo": "TodoWidget.qml", "weather": "WeatherWidget.qml", "focus": "FocusWidget.qml", "bars": "MusicBars.qml", "battery": "BatteryWidget.qml"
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
        x: group.island || Theme.barStyle === "floating" ? 6 : 0
        height: parent.height
        spacing: Config.v["bar.spacing"] ?? 0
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
                        item.limit = Qt.binding(() => group.limit - slot.x - row.x);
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
