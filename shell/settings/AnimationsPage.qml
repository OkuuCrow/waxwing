// How things move: speed, and windows opening and closing.

import QtQuick
import qs.tokens
import qs.parts

Column {
    id: page
    // The effects only run when things are allowed to move.
    function all(on) {
        Daemon.set("bar.drips", on);
        Daemon.set("look.loose", on);
        Daemon.set("look.flames", on ? "moving" : "none");
    }
    readonly property bool moves: Theme.playful || Theme.motion === "normal"

    SettingLines {
        width: parent.width
        keys: ["look.motion", "look.speed"]
    }
    Notice2 {
        visible: !page.moves
        text: qsTr("Animations are off or reduced, so windows just appear. Pick Playful or Smooth to use these.")
    }
    PictureChoice {
        width: parent.width
        setting: "windows.open_effect"
        opacity: page.moves ? 1 : 0.5
        picture: EffectPreview { opening: true }
    }
    PictureChoice {
        width: parent.width
        setting: "windows.close_effect"
        opacity: page.moves ? 1 : 0.5
        picture: EffectPreview { opening: false }
    }
    Section {
        width: parent.width
        title: qsTr("Wax, flames and feathers")
        help: qsTr("The small things that drip, burn and float around. The bar has to be Plain to drip.")
    }
    Row {
        spacing: Theme.s2
        bottomPadding: Theme.s1
        Btn { text: qsTr("Turn them all on"); onClicked: page.all(true) }
        Btn { text: qsTr("Turn them all off"); onClicked: page.all(false) }
    }
    SettingLines {
        width: parent.width
        keys: ["bar.drips", "look.flames", "workspaces.fly", "look.loose"]
    }
    Section {
        width: parent.width
        title: qsTr("On the bar")
    }
    SettingLines {
        width: parent.width
        keys: ["pins.magnify"]
    }
    component Notice2: Label {
        width: page.width
        topPadding: Theme.s2
        soft: true
        wrapMode: Text.WordWrap
    }
}
