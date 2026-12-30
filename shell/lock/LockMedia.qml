// What's playing, with buttons. Not there when nothing is.

import QtQuick
import Quickshell.Services.Mpris
import qs.tokens
import qs.parts

Row {
    id: media
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values.find(p => p.trackTitle) ?? null
    visible: player !== null && player.trackTitle !== ""
    spacing: Theme.s1

    IconButton {
        icon: "previous"
        label: qsTr("Previous")
        enabled: media.player?.canGoPrevious ?? false
        onClicked: media.player.previous()
    }
    IconButton {
        icon: media.player?.isPlaying ? "pause" : "play"
        label: media.player?.isPlaying ? qsTr("Pause") : qsTr("Play")
        enabled: media.player?.canTogglePlaying ?? false
        onClicked: media.player.togglePlaying()
    }
    IconButton {
        icon: "next"
        label: qsTr("Next")
        enabled: media.player?.canGoNext ?? false
        onClicked: media.player.next()
    }
    Item { width: Theme.s1; height: 1 }
    Column {
        anchors.verticalCenter: parent.verticalCenter
        Label {
            width: Math.min(implicitWidth, Theme.control * 9)
            text: media.player?.trackTitle ?? ""
        }
        Label {
            width: Math.min(implicitWidth, Theme.control * 9)
            visible: text !== ""
            text: media.player?.trackArtist ?? ""
            soft: true
            small: true
        }
    }
}
