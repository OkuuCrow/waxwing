// The bird: what it wears, and the 3D one that turns around.

import QtQuick
import qs.tokens
import qs.parts

Column {
    id: page
    readonly property bool spins: Config.v["look.spin"] ?? false

    // ---- A big one to look at
    Rectangle {
        width: parent.width
        height: Math.round(250 * Theme.scale)
        radius: Theme.radiusPanel
        color: Theme.raised
        Loader {
            id: stage
            anchors.centerIn: parent
            sourceComponent: page.spins ? solid : flat
        }
        Component { id: flat; Waxwing { size: Math.round(230 * Theme.scale) } }
        Component { id: solid; SpinningBird { size: Math.round(240 * Theme.scale); sheet: "big"; when: drag.active ? "pointed" : "always" } }
        DragHandler {
            id: drag
            target: null
            enabled: page.spins
            yAxis.enabled: false
            xAxis.onActiveValueChanged: delta => stage.item.place += delta * 0.4
        }
        HoverHandler { enabled: page.spins; cursorShape: Qt.OpenHandCursor }
        Label {
            visible: page.spins
            anchors { bottom: parent.bottom; bottomMargin: Theme.s2; horizontalCenter: parent.horizontalCenter }
            soft: true
            small: true
            text: qsTr("Drag it to turn it")
        }
    }
    Section { width: parent.width; title: qsTr("In 3D") }
    SettingLines {
        width: parent.width
        keys: ["look.spin", "look.spin_view", "look.spin_when", "look.spin_seconds", "look.spin_fps", "look.spin_battery"]
    }
    Section { width: parent.width; title: qsTr("The picture") }
    SettingLines { width: parent.width; keys: ["look.bird", "look.bar_bird"] }
    PictureChoice {
        width: parent.width
        setting: "look.outfit"
        across: Math.max(3, Math.floor(width / (104 * Theme.scale)))
        shape: 1
        picture: Item {
            property string value: ""
            property bool busy: false
            Waxwing {
                head: true
                anchors.centerIn: parent
                size: Math.round(parent.width * 0.82)
                wears: parent.value === "auto" ? Outfit.fitting(Shell.now, Outfit.music) : parent.value === "none" ? "" : parent.value
                scale: parent.busy && Theme.playful ? 1.1 : 1
                Behavior on scale { NumberAnimation { duration: Theme.quick; easing.type: Theme.curve } }
            }
            Label {
                visible: parent.value === "auto"
                anchors { right: parent.right; top: parent.top; margins: Theme.s1 }
                text: "?"
                heading: true
                color: Theme.tail
            }
        }
    }
}
