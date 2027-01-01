//@ pragma UseQApplication
//@ pragma DropExpensiveFonts

// The login screen. greetd starts it before anybody is logged in, so there is
// no waxwingd here. It looks like the lock screen on purpose.
//
// "waxwing-greeter copy-look" can give it your colours and wallpaper.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd
import Quickshell.Wayland
import qs.tokens
import qs.parts
import qs.greeter

ShellRoot {
    id: root
    Fonts {}
    Login { id: login }

    // Your colours, if somebody copied them here.
    property string wallpaper: Quickshell.shellPath("../data/wallpapers/autumn-path.jpg")
    FileView {
        path: login.folder + "/palette.json"
        printErrors: false
        onLoaded: {
            try {
                Theme.use(JSON.parse(text()));
            } catch (problem) {
                console.warn("palette.json can't be read:", problem);
            }
        }
    }
    FileView {
        path: login.folder + "/wallpaper"
        printErrors: false
        preload: true
        onLoaded: root.wallpaper = path
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: window
            required property var modelData
            readonly property bool main: modelData === Quickshell.screens[0]
            screen: modelData
            color: Theme.ground
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "waxwing-greeter"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: main ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            Image {
                anchors.fill: parent
                source: "file://" + root.wallpaper.split("/").map(encodeURIComponent).join("/")
                sourceSize: Qt.size(width, height)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
            Rectangle { anchors.fill: parent; color: Theme.ground; opacity: 0.8 }

            SystemClock { id: clock; precision: SystemClock.Minutes }
            Column {
                id: middle
                visible: window.main
                x: Math.round(Math.max(Theme.s4 * 2, window.width * 0.12))
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.control * 10
                spacing: Theme.s1

                Image {
                    width: Math.round(150 * Theme.scale)
                    height: width
                    sourceSize: Qt.size(width * 2, height * 2)
                    source: "file://" + Quickshell.shellPath("../assets/logo/waxwing-icon.svg")
                }
                Label { text: Format.time(clock.date); font.pixelSize: Theme.textHeading * 4; font.weight: Font.Normal }
                Label { text: clock.date.toLocaleDateString(Qt.locale(), Locale.LongFormat); font.pixelSize: Theme.textHeading; soft: true }
                Item { width: 1; height: Theme.s4 * 2 }

                // One person: only the name. More: pick one.
                Label { visible: login.people.length <= 1; bold: true; text: login.people[0]?.name ?? qsTr("There's nobody who can log in.") }
                Choice {
                    visible: login.people.length > 1
                    label: qsTr("Who are you?")
                    options: login.people.map(one => ({ value: one.user, label: one.name }))
                    current: login.user
                    onPicked: value => {
                        login.user = value;
                        login.message = "";
                        login.reset();
                    }
                }
                Item { width: 1; height: Theme.s1 }
                Row {
                    width: parent.width
                    spacing: Theme.s2
                    Field {
                        id: field
                        width: parent.width - enter.width - parent.spacing
                        secret: !login.visibleAnswer
                        hint: login.busy ? qsTr("Checking") : login.question || qsTr("Password")
                        onAccepted: enter.clicked()
                    }
                    IconButton {
                        id: enter
                        icon: "chevron-right"
                        label: qsTr("Log in")
                        enabled: !login.busy
                        onClicked: {
                            login.start(field.text);
                            field.text = "";
                        }
                    }
                }
                Item {
                    width: parent.width
                    height: Theme.control * 2
                    Label { width: parent.width; wrapMode: Text.WordWrap; text: login.message; color: login.problem ? Theme.hot : Theme.ink }
                }
            }
            Connections {
                target: login
                function onCleared() {
                    field.text = "";
                    field.focusNow();
                }
            }
            Component.onCompleted: if (main) field.focusNow()

            Row {
                visible: window.main
                x: middle.x - Theme.s3
                anchors { bottom: parent.bottom; bottomMargin: Theme.s4 * 2 }
                Btn { flat: true; icon: "sleep"; text: qsTr("Sleep"); onClicked: power.go("suspend") }
                Btn { flat: true; icon: "restart"; text: qsTr("Restart"); onClicked: power.go("reboot") }
                Btn { flat: true; icon: "power"; text: qsTr("Shut down"); onClicked: power.go("poweroff") }
            }
            Choice {
                visible: window.main && login.sessions.length > 1
                anchors { right: parent.right; rightMargin: middle.x; bottom: parent.bottom; bottomMargin: Theme.s4 * 2 }
                label: qsTr("Desktop")
                options: login.sessions.map(one => ({ value: one.name, label: one.name }))
                current: login.session?.name
                onPicked: value => login.session = login.sessions.find(one => one.name === value)
            }
            Label {
                visible: window.main && !Greetd.available
                anchors { top: parent.top; left: parent.left; margins: Theme.s4 }
                color: Theme.hot
                text: qsTr("greetd isn't running, so nobody can log in from here.")
            }
        }
    }
    Process {
        id: power
        function go(what) {
            // systemd or elogind, whichever is there.
            command = ["sh", "-c", 'systemctl "$1" 2>/dev/null || loginctl "$1"', "sh", what];
            running = true;
        }
    }
}
