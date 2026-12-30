// Everything you see on the lock screen of one monitor.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs.tokens
import qs.parts
import qs.bar

Item {
    id: screen
    required property var auth
    property string screenName: ""
    property bool covered: false      // niri says the screen is really locked

    // ---- The wallpaper, with enough of our own colour on it to read text
    Rectangle {
        anchors.fill: parent
        color: Theme.ground
    }
    Image {
        anchors.fill: parent
        readonly property string path: (Config.v["wallpaper.monitors"] ?? {})[screen.screenName] || Daemon.wallpaper.path || ""
        source: path ? "file://" + path.split("/").map(encodeURIComponent).join("/") : ""
        sourceSize: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        opacity: status === Image.Ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.open } }
    }
    Rectangle {
        anchors.fill: parent
        color: Theme.ground
        opacity: 0.8
    }
    // Clicking anywhere puts you back in the password box.
    MouseArea {
        anchors.fill: parent
        onClicked: field.focusNow()
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
    CapsLock { id: caps }

    Column {
        id: middle
        readonly property int wide: Theme.control * 10
        x: Math.round(Math.max(Theme.s4 * 2, screen.width * 0.12))
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(wide, screen.width - x * 2)
        spacing: Theme.s1

        Flame { blowOut: screen.covered }
        Label {
            text: Format.time(clock.date)
            font.pixelSize: Theme.textHeading * 4
            font.weight: Font.Normal
            Accessible.role: Accessible.StaticText
        }
        Label {
            text: clock.date.toLocaleDateString(Qt.locale(), Locale.LongFormat)
            font.pixelSize: Theme.textHeading
            soft: true
        }

        Item { width: 1; height: Theme.s4 * 2 }
        Label {
            width: parent.width
            text: person.name
            bold: true
        }
        Item { width: 1; height: Theme.s1 }
        Row {
            width: parent.width
            spacing: Theme.s2
            Field {
                id: field
                width: parent.width - enter.width - parent.spacing
                secret: !(screen.auth.question !== "" && screen.auth.questionVisible)
                label: screen.auth.question || qsTr("Password")
                hint: screen.auth.checking ? qsTr("Checking") : label
                onEdited: text => screen.auth.typed = text
                onAccepted: screen.auth.submit()
                onKeyPressed: event => {
                    caps.key(event);
                    if (event.key === Qt.Key_Escape)
                        screen.auth.typed = "";
                }
                // Other monitors show the same text.
                Connections {
                    target: screen.auth
                    function onTypedChanged() {
                        if (field.text !== screen.auth.typed)
                            field.text = screen.auth.typed;
                    }
                }
            }
            IconButton {
                id: enter
                icon: "chevron-right"
                label: qsTr("Unlock")
                enabled: !screen.auth.checking
                onClicked: {
                    screen.auth.submit();
                    field.focusNow();
                }
            }
        }
        Item { width: 1; height: Theme.s1 }

        // ---- What went wrong, if something did. This keeps its space, so
        // the rest doesn't jump around.
        Item {
            width: parent.width
            height: Math.max(Theme.control * 2, notes.implicitHeight)
            Column {
                id: notes
                width: parent.width
                spacing: Theme.s1
                Note { text: screen.auth.message; Accessible.role: Accessible.AlertMessage }
                Note { text: screen.auth.pamText; soft: true }
                Note { text: caps.on ? qsTr("Caps Lock is on.") : ""; icon: "warning" }
                Note { text: screen.auth.fingerprintText; soft: true }
            }
        }
    }
    component Note: Row {
        id: note
        property string text: ""
        property string icon: ""
        property bool soft: false
        visible: text !== ""
        width: parent.width
        spacing: Theme.s2
        Icon {
            visible: note.icon !== ""
            name: note.icon
            color: Theme.tail
            anchors.verticalCenter: parent.verticalCenter
        }
        Label {
            width: parent.width - (note.icon ? Theme.icon + Theme.s2 : 0)
            text: note.text
            soft: note.soft
            wrapMode: Text.WordWrap
        }
    }

    // ---- Along the bottom
    LockPower {
        id: power
        x: middle.x - Theme.s3        // so the words line up, not the button
        anchors { bottom: parent.bottom; bottomMargin: Theme.s4 * 2 }
        onFinished: field.focusNow()
    }
    Row {
        id: corner
        anchors { right: parent.right; rightMargin: middle.x; bottom: parent.bottom; bottomMargin: Theme.s4 * 2 }
        height: Theme.control
        spacing: Theme.s4
        Row {
            visible: unseen.count > 0
            height: parent.height
            spacing: Theme.s2
            Icon { name: "bell"; color: Theme.inkSoft; anchors.verticalCenter: parent.verticalCenter }
            Label {
                text: unseen.count === 1 ? qsTr("1 notification") : qsTr("%1 notifications").arg(unseen.count)
                soft: true
                anchors.verticalCenter: parent.verticalCenter
            }
        }
        Btn {
            readonly property var layouts: Daemon.niri.layouts?.names ?? []
            visible: layouts.length > 1
            flat: true
            icon: "keyboard"
            text: layouts[Daemon.niri.layouts?.current_idx ?? 0] ?? ""
            Accessible.name: qsTr("Keyboard layout: %1").arg(text)
            onClicked: {
                Daemon.niriDo("SwitchLayout", { layout: "Next" });
                field.focusNow();
            }
        }
        BatteryMark {
            readonly property var battery: UPower.displayDevice
            visible: battery?.isLaptopBattery ?? false
            percent: Math.round((battery?.percentage ?? 0) * 100)
            charging: battery?.state === UPowerDeviceState.Charging
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    LockMedia {
        anchors { right: parent.right; rightMargin: middle.x; bottom: corner.top; bottomMargin: Theme.s3 }
    }

    // ---- How many notifications came in. Only the number, never the text.
    FileView {
        id: unseen
        readonly property bool wanted: Config.v["lock.show_notifications"] === "count"
        readonly property string folder: Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"
        property int count: 0
        path: wanted ? folder + "/waxwing/notifications.json" : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onPathChanged: if (!path) count = 0
        onLoaded: {
            try {
                const number = JSON.parse(text()).unseen;
                count = typeof number === "number" && number > 0 ? Math.floor(number) : 0;
            } catch (problem) {
                count = 0;
            }
        }
    }

    // ---- Your full name if the system knows it, or else your user name
    FileView {
        id: person
        readonly property string user: Quickshell.env("USER") || Quickshell.env("LOGNAME") || ""
        readonly property string home: Quickshell.env("HOME") || ""
        readonly property string name: {
            const lines = text().split("\n").map(line => line.split(":"));
            const mine = lines.find(parts => user !== "" ? parts[0] === user : parts[5] === home);
            return mine?.[4]?.split(",")[0] || user || mine?.[0] || "";
        }
        path: "/etc/passwd"
        blockLoading: true
        printErrors: false
    }

    Component.onCompleted: {
        field.text = auth.typed;
        field.focusNow();
    }
}
