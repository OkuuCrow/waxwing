// Dancing bars right on the wallpaper. They lie flat when nothing plays.

import QtQuick
import qs.tokens
import qs.parts

Item {
    width: Math.round(560 * Theme.scale)
    height: Math.round(130 * Theme.scale)
    DancingBars {
        anchors.fill: parent
        count: Config.v["music.desktop_bars"] ?? 32
        // No need to listen when a fullscreen window covers it.
        watching: !Shell.fullscreen
        opacity: Music.playing ? 0.92 : 0.25
        Behavior on opacity { NumberAnimation { duration: Theme.ms(600) } }
    }
    Label {
        visible: Music.missing
        anchors.centerIn: parent
        text: qsTr("The dancing bars need cava. Install it and try again.")
    }
}
