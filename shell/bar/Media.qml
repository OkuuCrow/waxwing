// What's playing. Not there when nothing is.

import QtQuick
import Quickshell.Services.Mpris
import qs.tokens
import qs.parts

BarButton {
    id: button
    panel: "media"
    hue: 4
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null
    visible: player !== null && player.trackTitle !== ""
    tip: player ? [player.trackTitle, player.trackArtist].filter(t => t).join("\n") : ""
    onMiddleClicked: player?.togglePlaying()
    onScrolled: steps => steps > 0 ? player?.next() : player?.previous()
    Row {
        spacing: 6
        height: parent.height
        Icon { visible: !dancing.visible; name: button.player?.isPlaying ? "pause" : "play"; size: 12; color: button.tint; anchors.verticalCenter: parent.verticalCenter }
        // Little bars that jump around while something plays. They take four
        // steps a second instead of moving smoothly, which uses less power.
        Row {
            id: dancing
            visible: Theme.playful && (button.player?.isPlaying ?? false)
            property int step: 0
            spacing: 2
            height: 13
            anchors.verticalCenter: parent.verticalCenter
            Timer { interval: 240; repeat: true; running: dancing.visible && button.visible; onTriggered: dancing.step += 1 }
            Repeater {
                model: 3
                Rectangle {
                    required property int index
                    anchors.bottom: parent.bottom
                    width: 3
                    radius: 1.5
                    height: 4 + Math.abs(Math.sin(dancing.step * (1.3 + index * 0.7) + index * 2)) * 9
                    color: Theme.lively === 0 ? Theme.inkSoft : Theme.hue([0, 1, 3][index])
                }
            }
        }
        Label {
            text: Format.middle(button.player?.trackTitle ?? "", 28)
            soft: true
            font.pixelSize: Theme.textBar
            elide: Text.ElideNone
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
