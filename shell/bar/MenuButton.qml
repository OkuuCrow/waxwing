// The bird. Opens the launcher. Right-click for the menu.

import QtQuick
import Quickshell
import qs.tokens
import qs.parts

BarButton {
    id: button
    tip: qsTr("Search apps, files and more")
    onClicked: Shell.launcher = Shell.launcher === "" ? "all" : ""
    onRightClicked: menu.openAt(button)
    Bird {
        anchors.verticalCenter: parent.verticalCenter
        size: Math.min(22, button.height - 12)
        asleep: Shell.dnd
    }
    Menu {
        id: menu
        items: [
            { text: qsTr("Settings"), icon: "settings", run: () => Quickshell.execDetached(["waxwing", "settings"]) },
            { text: qsTr("Change wallpaper"), icon: "image", run: () => Shell.toggle("wallpaper", button.output) },
            { text: qsTr("Every shortcut"), icon: "keyboard", run: () => Shell.keysOpen = true },
            { text: Config.v["notifications.dnd"] ? qsTr("Turn off Do Not Disturb") : qsTr("Do Not Disturb"), icon: "moon", run: () => Daemon.set("notifications.dnd", !Config.v["notifications.dnd"]) },
            { line: true },
            { text: qsTr("Lock"), icon: "lock", run: () => Daemon.ask("lock") },
            { text: qsTr("Shut down..."), icon: "power", run: () => Shell.powerMenu = true }
        ]
    }
}
