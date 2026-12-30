// What's playing. Not there when nothing is.

import QtQuick
import Quickshell.Services.Mpris
import qs.tokens
import qs.parts

BarButton {
    id: button
    panel: "media"
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null
    visible: player !== null && player.trackTitle !== ""
    tip: player ? [player.trackTitle, player.trackArtist].filter(t => t).join("\n") : ""
    onMiddleClicked: player?.togglePlaying()
    onScrolled: steps => steps > 0 ? player?.next() : player?.previous()
    Row {
        spacing: 6
        height: parent.height
        Icon { name: button.player?.isPlaying ? "pause" : "play"; size: 12; color: Theme.inkSoft; anchors.verticalCenter: parent.verticalCenter }
        Label {
            text: Format.middle(button.player?.trackTitle ?? "", 28)
            soft: true
            font.pixelSize: Theme.textBar
            elide: Text.ElideNone
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
