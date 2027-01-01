// The bird. Opens the launcher. Right-click for the menu.

import QtQuick
import Quickshell
import qs.tokens
import qs.parts

BarButton {
    id: button
    tip: qsTr("Search apps, files and more")
    onClicked: {
        bird.peck();
        Shell.launcher = Shell.launcher === "" ? "all" : "";
    }
    onRightClicked: menu.openAt(button)
    onScrolled: steps => bird.turned(steps)
    LiveBird {
        id: bird
        anchors.verticalCenter: parent.verticalCenter
        size: Math.max(16, button.height - 9)
        looking: button.hovered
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
