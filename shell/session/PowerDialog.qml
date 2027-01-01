// The window of the power menu.

import QtQuick
import qs.tokens
import qs.parts

Dialog {
    id: dialog
    title: qsTr("Power menu")
    boxWidth: Math.round(300 * Theme.scale)

    readonly property var choices: [
        { what: "lock", key: "L", icon: "lock", text: qsTr("Lock") },
        { what: "sleep", key: "S", icon: "sleep", text: qsTr("Sleep") },
        { what: "logout", key: "O", icon: "logout", text: qsTr("Log out"), doing: qsTr("Logging out") },
        { what: "restart", key: "R", icon: "restart", text: qsTr("Restart"), doing: qsTr("Restarting") },
        { what: "shutdown", key: "D", icon: "power", text: qsTr("Shut down"), doing: qsTr("Shutting down") }
    ]
    property int selected: 0
    property var chosen: null       // what's being counted down
    property int left: 0            // seconds to go
    property string problem: ""

    onShownChanged: {
        if (shown) {
            selected = 0;
            problem = "";
            list.forceActiveFocus();
            justOpened.start();
        } else {
            chosen = null;
        }
    }

    // The menu can open right under the mouse. That's not choosing something.
    Timer {
        id: justOpened
        interval: 300
    }

    function choose(choice) {
        problem = "";
        // Locking and sleeping don't lose anything, so do those right away.
        if (!choice.doing) {
            run(choice.what);
            return;
        }
        left = Config.v["power.confirm_seconds"] ?? 5;
        if (left <= 0) {
            run(choice.what);
            return;
        }
        chosen = choice;
        undo.forceActiveFocus();
    }
    function cancel() {
        chosen = null;
        list.forceActiveFocus();
        justOpened.restart();
    }
    function run(what) {
        chosen = null;
        const cmd = what === "lock" ? "lock" : "power";
        Daemon.ask(cmd, { what: what }, (answer, error) => {
            problem = error ?? "";
            if (error)
                list.forceActiveFocus();
            else
                dismissed();
        });
    }
    Timer {
        interval: 1000
        repeat: true
        running: dialog.chosen !== null
        onTriggered: {
            dialog.left -= 1;
            if (dialog.left <= 0)
                dialog.run(dialog.chosen.what);
        }
    }

    // "3 windows are still open: Firefox, foot"
    readonly property string stillOpen: {
        const count = Daemon.windows.length;
        if (count === 0)
            return "";
        const names = [...new Set(Daemon.windows.map(w => Apps.name(w.app_id)))];
        const some = names.slice(0, 4).join(", ") + (names.length > 4 ? "…" : "");
        if (count === 1)
            return qsTr("1 window is still open: %1").arg(some);
        return qsTr("%1 windows are still open: %2").arg(count).arg(some);
    }

    // Only one of these two shows at a time. The outer column makes the box
    // fit the one that does.
    Column {
        width: parent.width

        // ---- The list
        Column {
            id: list
            width: parent.width
            visible: dialog.chosen === null
            focus: true
            spacing: Theme.s1

            Keys.onUpPressed: dialog.selected = (dialog.selected + dialog.choices.length - 1) % dialog.choices.length
            Keys.onDownPressed: dialog.selected = (dialog.selected + 1) % dialog.choices.length
            Keys.onReturnPressed: dialog.choose(dialog.choices[dialog.selected])
            Keys.onSpacePressed: dialog.choose(dialog.choices[dialog.selected])
            Keys.onPressed: event => {
                const choice = dialog.choices.find(c => c.key === event.text.toUpperCase());
                if (choice)
                    dialog.choose(choice);
            }

            Repeater {
                model: dialog.choices
                ListItem {
                    required property var modelData
                    required property int index
                    width: list.width
                    icon: modelData.icon
                    tint: modelData.what === "shutdown" ? Theme.hot : Theme.hue([3, 4, 1, 2][index] ?? 0)
                    title: modelData.text
                    selected: dialog.selected === index
                    activeFocusOnTab: false
                    onHoveredChanged: if (hovered && !justOpened.running) dialog.selected = index
                    onClicked: dialog.choose(modelData)
                    Label {
                        text: modelData.key
                        mono: true
                        soft: true
                        small: true
                        rightPadding: Theme.s1
                    }
                }
            }
            Label {
                visible: text !== ""
                width: parent.width
                leftPadding: Theme.s2 + 2
                topPadding: Theme.s2
                text: dialog.problem || dialog.stillOpen
                soft: true
                small: true
                wrapMode: Text.WordWrap
            }
        }

        // ---- Counting down
        Column {
            width: parent.width
            visible: dialog.chosen !== null
            spacing: Theme.s2
            Label {
                text: dialog.chosen ? qsTr("%1 in %2").arg(dialog.chosen.doing).arg(dialog.left) : ""
                heading: true
                Accessible.role: Accessible.AlertMessage
            }
            Label {
                width: parent.width
                visible: text !== ""
                text: dialog.stillOpen
                soft: true
                wrapMode: Text.WordWrap
            }
            Item { width: 1; height: Theme.s1 }
            Row {
                spacing: Theme.s2
                Btn {
                    id: undo
                    text: qsTr("Undo")
                    primary: true
                    Keys.onEscapePressed: dialog.cancel()
                    onClicked: dialog.cancel()
                    KeyNavigation.right: now
                }
                Btn {
                    id: now
                    text: dialog.chosen ? qsTr("%1 now").arg(dialog.chosen.text) : ""
                    KeyNavigation.left: undo
                    Keys.onEscapePressed: dialog.cancel()
                    onClicked: dialog.run(dialog.chosen.what)
                }
            }
        }
    }
}
