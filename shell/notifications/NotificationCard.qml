// One notification that popped up. Click it to open what it's about, or
// swipe it to the side to get rid of it.

import QtQuick
import qs.tokens
import qs.parts

Item {
    id: card
    property var entry: ({})
    property bool toRight: true         // which side it leaves to
    readonly property bool replying: buttons.replying
    readonly property bool busy: hover.hovered || replying || drag.active || menu.visible
    readonly property bool stays: (entry.critical ?? false) || (entry.stays ?? false)

    implicitHeight: Math.max(picture.height, words.height) + Theme.s3 * 2

    // ---- Coming and going
    opacity: 0
    readonly property string how: Config.v["notifications.arrive"] ?? "slide"
    property real shift: how !== "slide" ? 0 : (toRight ? 1 : -1) * (Theme.playful ? 90 : 24)
    property real fall: how === "drop" ? -70 : 0
    property real size: how === "pop" ? 0.6 : 1
    Component.onCompleted: arrive.start()
    ParallelAnimation {
        id: arrive
        NumberAnimation { target: card; property: "opacity"; to: 1; duration: Theme.open; easing.type: Easing.OutCubic }
        NumberAnimation { target: card; property: "shift"; to: 0; duration: Theme.ms(380); easing.type: Theme.curve; easing.overshoot: 1.2 }
        NumberAnimation { target: card; property: "fall"; to: 0; duration: Theme.ms(520); easing.type: Theme.playful ? Easing.OutBounce : Easing.OutCubic }
        NumberAnimation { target: card; property: "size"; to: 1; duration: Theme.ms(340); easing.type: Theme.curve; easing.overshoot: 2.4 }
    }
    property var afterwards: null
    ParallelAnimation {
        id: leave
        NumberAnimation { target: card; property: "opacity"; to: 0; duration: Theme.close }
        NumberAnimation { target: card; property: "shift"; to: card.shift + (card.shift < 0 || (card.shift === 0 && !card.toRight) ? -80 : 80); duration: Theme.close; easing.type: Easing.InCubic }
        onFinished: card.afterwards?.()
    }
    function goAway(then) {
        if (leave.running)
            return;
        afterwards = then;
        leave.start();
    }
    function timeUp() {
        goAway(() => NotificationStore.hide(entry.key));
    }
    function dismiss() {
        goAway(() => NotificationStore.dismiss(entry.key));
    }

    // Starts again after you stop pointing at it, or if the app changed it.
    onEntryChanged: if (clock.running) clock.restart()
    Timer {
        id: clock
        interval: (Config.v["notifications.seconds"] ?? 6) * 1000
        running: !card.stays && !card.busy && !leave.running
        onTriggered: card.timeUp()
    }
    Item {
        id: moving
        width: parent.width
        height: parent.height
        x: card.shift + (drag.active ? drag.translation.x : 0)
        y: card.fall
        scale: card.size
        // It tips over a bit while you drag it away.
        rotation: Theme.playful ? x / 26 : 0
        opacity: 1 - Math.min(0.8, Math.abs(drag.active ? drag.translation.x : 0) / width)

        Shadow { size: 12 }
        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusPanel
            color: Theme.plate
            // It's small and can land on a window of the same colour.
            border.width: 1
            border.color: Theme.line
        }
        // How long it's still here for.
        Rectangle {
            id: timeLeft
            visible: (Config.v["notifications.timer"] ?? true) && clock.running && !Theme.still
            anchors { bottom: parent.bottom; bottomMargin: 1 }
            x: Theme.radiusPanel
            height: 2
            radius: 1
            color: Theme.lively > 0 ? Theme.tip : Theme.inkSoft
            opacity: 0.8
            NumberAnimation on width {
                running: timeLeft.visible
                from: moving.width - Theme.radiusPanel * 2
                to: 0
                duration: clock.interval
            }
        }
        // Marks the ones that can't wait.
        Rectangle {
            visible: card.entry.critical ?? false
            x: Theme.s1
            y: Theme.s3
            width: 3
            height: parent.height - Theme.s3 * 2
            radius: 1
            color: Theme.tail
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: event => {
                if (event.button === Qt.RightButton && card.entry.kind === "app") {
                    spot.x = event.x;
                    spot.y = event.y;
                    menu.openAt(spot);
                } else if (event.button === Qt.LeftButton && card.entry.kind === "missed") {
                    card.dismiss();
                    Shell.openPanel("notifications");
                } else if (event.button === Qt.LeftButton && NotificationStore.activate(card.entry.key)) {
                    card.timeUp();
                } else {
                    card.dismiss();
                }
            }
            Item { id: spot; width: 1; height: 1 }
        }
        DragHandler {
            id: drag
            target: null
            yAxis.enabled: false
            property real last: 0
            onTranslationChanged: if (active) last = translation.x
            onActiveChanged: {
                if (active) {
                    last = 0;
                } else if (Math.abs(last) > card.width / 4) {
                    card.shift = last;
                    card.dismiss();
                }
            }
        }

        NotificationPicture {
            id: picture
            x: Theme.s3 + 2
            y: Theme.s3
            size: Math.round(32 * Theme.scale)
            entry: card.entry
        }
        Column {
            id: words
            anchors { left: picture.right; leftMargin: Theme.s3; right: parent.right; rightMargin: Theme.s3 }
            // One line on its own sits in the middle of the picture.
            y: Theme.s3 - 2 + Math.max(0, (picture.height - height) / 2)
            spacing: 2
            Label {
                visible: card.entry.kind !== "notice" && card.entry.kind !== "missed" && text !== ""
                width: parent.width - close.width
                text: card.entry.app ?? ""
                soft: true
                small: true
            }
            Label {
                width: parent.width - (card.entry.kind === "app" ? 0 : close.width)
                text: card.entry.title ?? ""
                bold: true
                wrapMode: Text.Wrap
                maximumLineCount: card.entry.kind === "app" ? 2 : 4
            }
            Label {
                visible: text !== ""
                width: parent.width
                text: card.entry.body ?? ""
                wrapMode: Text.Wrap
                // Pointing at it shows the rest.
                maximumLineCount: hover.hovered ? 14 : 4
            }
            Item {
                visible: !buttons.empty
                width: 1
                height: Theme.s1
            }
            NotificationButtons {
                id: buttons
                width: parent.width
                entry: card.entry
                onUsed: card.timeUp()
            }
        }
        IconButton {
            id: close
            anchors { right: parent.right; top: parent.top; margins: Theme.s1 }
            opacity: hover.hovered || activeFocus ? 1 : 0
            implicitHeight: Math.round(24 * Theme.scale)
            icon: "close"
            label: qsTr("Close")
            onClicked: card.dismiss()
        }
    }
    HoverHandler { id: hover }

    Menu {
        id: menu
        items: [
            { text: qsTr("Show it again in 30 min"), icon: "alarm", run: () => NotificationStore.snoozeEntry(card.entry, 30) },
            { text: qsTr("Send %1 straight to history").arg(card.entry.app), icon: "bell-off", run: () => {
                NotificationStore.setListed("notifications.quiet", card.entry, true);
                card.dismiss();
            } },
            { text: qsTr("Never show %1").arg(card.entry.app), icon: "eye-off", run: () => {
                NotificationStore.setListed("notifications.never", card.entry, true);
                NotificationStore.forget([card.entry.key]);
            } }
        ]
    }
}
