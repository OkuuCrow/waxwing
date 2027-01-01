// Bars that dance to the music. Not there when nothing plays.
import QtQuick
import Quickshell.Services.Mpris
import qs.tokens
import qs.parts

BarButton {
    id: button
    panel: "media"
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? null
    visible: player !== null && !Music.missing && Theme.motion !== "off"
    tip: player ? [player.trackTitle, player.trackArtist].filter(t => t).join("\n") : ""
    onMiddleClicked: player?.togglePlaying()
    DancingBars {
        anchors.verticalCenter: parent.verticalCenter
        count: Config.v["music.bars"] ?? 14
        width: count * 5
        height: Math.min(20, button.height - 14)
        watching: button.visible && !Shell.fullscreen
    }
}
