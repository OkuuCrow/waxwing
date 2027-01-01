// Step 2: how playful it should be. These are the looks from Settings.

import QtQuick
import qs.tokens
import qs.parts
import qs.settings

Item {
    id: step
    property var looks: []
    property string used: "clean"
    Component.onCompleted: Daemon.ask("look.ready", {}, answer => looks = answer ?? [])

    Grid {
        id: grid
        width: parent.width
        columns: 4
        spacing: Theme.s3
        Repeater {
            model: step.looks
            Tile {
                id: tile
                required property var modelData
                width: Math.floor((grid.width - grid.spacing * 3) / 4)
                shape: 0.56
                title: modelData.name
                chosen: step.used === modelData.id
                onClicked: {
                    step.used = modelData.id;
                    Daemon.ask("look.use", { id: modelData.id });
                }
                MiniDesktop { anchors.fill: parent; original: true; look: tile.modelData.settings; busy: tile.busy }
            }
        }
    }
}
