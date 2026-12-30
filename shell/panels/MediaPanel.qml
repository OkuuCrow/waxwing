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
            Rectangle {
                width: 84
                height: 84
                radius: Theme.radiusField
                color: Theme.raised
                clip: true
                Icon { visible: cover.status !== Image.Ready; anchors.centerIn: parent; name: "headphones"; size: 28; color: Theme.inkSoft }
                Image {
                    id: cover
                    anchors.fill: parent
                    source: panel.player?.trackArtUrl ?? ""
                    sourceSize: Qt.size(168, 168)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }
            Column {
                width: parent.width - 84 - Theme.s3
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
            IconButton { icon: panel.player?.isPlaying ? "pause" : "play"; label: panel.player?.isPlaying ? qsTr("Pause") : qsTr("Play"); enabled: panel.player?.canTogglePlaying ?? false; onClicked: panel.player.togglePlaying() }
            IconButton { icon: "next"; label: qsTr("Next"); enabled: panel.player?.canGoNext ?? false; onClicked: panel.player.next() }
        }
    }
}
