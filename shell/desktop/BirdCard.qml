// The bird, sitting on your desktop. Drag it to turn it around when it's
// the 3D one. Click it and it hops.

import QtQuick
import Quickshell
import qs.tokens
import qs.parts

Item {
    id: card
    width: Math.round(190 * Theme.scale)
    height: width
    readonly property bool spins: Config.v["look.spin"] ?? false
    Loader {
        id: picture
        anchors.fill: parent
        sourceComponent: card.spins ? solid : flat
        transform: Translate { id: lift }
    }
    Component { id: flat; Waxwing { size: card.width; asleep: Shell.dnd } }
    Component { id: solid; SpinningBird { size: card.width; sheet: "big"; allowed: !Shell.fullscreen && !drag.active } }
    DragHandler {
        id: drag
        target: null
        xAxis.onActiveValueChanged: delta => { if (card.spins) picture.item.place += delta * 0.5; }
        yAxis.enabled: false
    }
    TapHandler {
        onTapped: if (Theme.playful) jump.restart()
        onDoubleTapped: Quickshell.execDetached(["waxwing", "settings", "The bird"])
    }
    SequentialAnimation {
        id: jump
        NumberAnimation { target: lift; property: "y"; to: -26; duration: Theme.ms(170); easing.type: Easing.OutQuad }
        NumberAnimation { target: lift; property: "y"; to: 0; duration: Theme.ms(320); easing.type: Easing.OutBounce }
    }
}
