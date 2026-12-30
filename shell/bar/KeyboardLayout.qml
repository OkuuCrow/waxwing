// The keyboard layout, like "US". Only there if you have more than one.
import QtQuick
import qs.tokens
import qs.parts

BarButton {
    readonly property var layouts: Daemon.niri.layouts?.names ?? []
    readonly property string current: layouts[Daemon.niri.layouts?.current_idx ?? 0] ?? ""
    visible: layouts.length > 1
    tip: current
    onClicked: Daemon.niriDo("SwitchLayout", { layout: "Next" })
    // "English (US)" -> "US", "Russian" -> "RU"
    Label {
        text: (current.match(/\(([^)]{2,3})\)/)?.[1] ?? current.slice(0, 2)).toUpperCase()
        font.pixelSize: Theme.textBar
        bold: true
        anchors.verticalCenter: parent.verticalCenter
    }
}
