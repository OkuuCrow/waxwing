// What's playing, with controls. If two things are playing you can choose.

import QtQuick
import Quickshell.Services.Mpris
import qs.tokens
import qs.parts

Panel {
    id: panel
    name: "media"
    panelWidth: 340
    readonly property var players: Mpris.players.values
    property int picked: -1
    readonly property var player: players[picked] ?? players.find(p => p.isPlaying) ?? players[0] ?? null

    // Players don't say when the position moves, so ask once a second.
    Timer {
        running: panel.wanted && (panel.player?.isPlaying ?? false)
        interval: 1000
        repeat: true
        onTriggered: panel.player.positionChanged()
    }

    Column {
        width: parent.width
        spacing: Theme.s3
        Choice {
            visible: panel.players.length > 1
            width: parent.width
            label: qsTr("Player")
            options: panel.players.map((p, i) => ({ value: i, label: p.identity }))
            current: panel.players.indexOf(panel.player)
            onPicked: value => panel.picked = value
        }
        Row {
            width: parent.width
            spacing: Theme.s3
            Item {
                id: sleeve
                readonly property bool record: Theme.lively > 0
                width: 84 + (record ? 34 : 0)
                height: 84
                // A record that slides out of its sleeve and turns while it plays.
                Rectangle {
                    id: disc
                    visible: sleeve.record
                    readonly property bool out: panel.player?.isPlaying ?? false
                    width: 78
                    height: 78
                    y: 3
                    radius: 39
                    x: out ? 38 : 4
                    color: "#17161a"
                    Behavior on x { NumberAnimation { duration: Theme.ms(520); easing.type: Theme.curve; easing.overshoot: 1.2 } }
                    NumberAnimation on rotation {
                        running: disc.visible && panel.wanted && !Theme.still
                        paused: running && !disc.out
                        from: 0
                        to: 360
                        duration: 3600
                        loops: Animation.Infinite
                    }
                    Repeater {
                        model: 3
                        Rectangle { required property int index; anchors.centerIn: parent; width: 66 - index * 11; height: width; radius: width / 2; color: "transparent"; border.width: 1; border.color: "#2c2a31" }
                    }
                    Rectangle { anchors.centerIn: parent; width: 28; height: 28; radius: 14; color: Theme.tip }
                    // A bit of shine, so you can see it turn.
                    Rectangle { x: 38; y: 5; width: 2; height: 20; radius: 1; color: "#4a4752" }
                    Rectangle { x: 38; y: 53; width: 2; height: 20; radius: 1; color: "#4a4752" }
                }
                Rectangle {
                    width: 84
                    height: 84
                    radius: Theme.radiusField
                    color: Theme.raised
                    clip: true
                    Icon { visible: cover.status !== Image.Ready; anchors.centerIn: parent; name: "headphones"; size: 28; color: Theme.hue(4) }
                    Image {
                        id: cover
                        anchors.fill: parent
                        source: panel.player?.trackArtUrl ?? ""
                        sourceSize: Qt.size(168, 168)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                }
            }
            Column {
                width: parent.width - sleeve.width - Theme.s3
                spacing: 2
                Label { width: parent.width; text: panel.player?.trackTitle || qsTr("Nothing playing."); bold: true; wrapMode: Text.WordWrap; maximumLineCount: 2 }
                Label { width: parent.width; text: panel.player?.trackArtist ?? ""; soft: true }
                Label { width: parent.width; text: panel.player?.trackAlbum ?? ""; soft: true; small: true }
            }
        }
        Item {
            visible: (panel.player?.lengthSupported ?? false) && panel.player.length > 0
            width: parent.width
            height: 38
            Slider {
                width: parent.width
                label: qsTr("Position")
                to: Math.max(1, panel.player?.length ?? 1)
                value: panel.player?.position ?? 0
                enabled: panel.player?.canSeek ?? false
                onReleased: value => panel.player.position = value
            }
            Label { anchors.bottom: parent.bottom; text: Format.clock(panel.player?.position ?? 0); mono: true; small: true; soft: true }
            Label { anchors { bottom: parent.bottom; right: parent.right } text: Format.clock(panel.player?.length ?? 0); mono: true; small: true; soft: true }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.s2
            IconButton { icon: "previous"; label: qsTr("Previous"); enabled: panel.player?.canGoPrevious ?? false; onClicked: panel.player.previous() }
            Btn { primary: true; icon: panel.player?.isPlaying ? "pause" : "play"; Accessible.name: panel.player?.isPlaying ? qsTr("Pause") : qsTr("Play"); enabled: panel.player?.canTogglePlaying ?? false; onClicked: panel.player.togglePlaying() }
            IconButton { icon: "next"; label: qsTr("Next"); enabled: panel.player?.canGoNext ?? false; onClicked: panel.player.next() }
        }
    }
}
