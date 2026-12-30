//@ pragma AppId waxwing-settings
//@ pragma UseQApplication
//@ pragma DropExpensiveFonts
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_WAYLAND_DISABLE_WINDOWDECORATION=1

// The Settings app. It's its own program, so it uses no memory when it's
// closed. The pages are in settings/, and settings/Pages.qml lists them.

import QtQuick
import QtQuick.Window
import Quickshell
import qs.tokens
import qs.parts
import qs.settings

ShellRoot {
    Fonts {}

    FloatingWindow {
        id: window
        title: qsTr("Settings")
        implicitWidth: 980
        implicitHeight: 680
        minimumSize: Qt.size(720, 480)
        color: Theme.ground
        onClosed: Qt.quit()

        Item {
            id: root
            anchors.fill: parent

            Shortcut {
                sequence: "Ctrl+F"
                enabled: !Pages.listening
                onActivated: sidebar.search()
            }
            Shortcut {
                sequence: "Ctrl+Q"
                enabled: !Pages.listening
                onActivated: Qt.quit()
            }

            Sidebar {
                id: sidebar
                width: Math.round(Math.min(window.width * 0.34, 214 * Theme.scale))
                height: parent.height
            }
            Rectangle {
                anchors { left: sidebar.right; top: parent.top; bottom: parent.bottom }
                width: 1
                color: Theme.line
            }
            PageFrame {
                id: frame
                anchors { left: sidebar.right; leftMargin: 1; right: parent.right; top: parent.top; bottom: parent.bottom }
            }

            // Scroll to whatever the Tab key lands on.
            readonly property Item focused: Window.activeFocusItem
            onFocusedChanged: if (focused) frame.show(focused)
        }
        // "waxwing settings Rules" opens straight on that page.
        Component.onCompleted: {
            Pages.openNamed(Quickshell.env("WAXWING_PAGE") || "");
            if (Quickshell.env("WAXWING_RULE_APP"))
                Pages.open("Rules");
        }
    }
}
