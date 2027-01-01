// A setting where every option is a picture instead of a word.

import QtQuick
import qs.tokens
import qs.parts

Column {
    id: choice
    property string setting: ""
    property int across: Math.max(2, Math.floor(width / (150 * Theme.scale)))
    property real shape: 0.62
    // Draws one option. It gets "value" and "busy".
    property Component picture
    readonly property var info: Pages.info(setting) ?? { label: "", help: "", options: [] }

    Section {
        width: parent.width
        title: choice.info.label
        help: choice.info.help ?? ""
        setting: choice.setting
    }
    Grid {
        width: parent.width
        columns: choice.across
        spacing: Theme.s2 + 2
        Repeater {
            model: choice.info.options
            Tile {
                id: tile
                required property var modelData
                width: Math.floor((choice.width - (choice.across - 1) * (Theme.s2 + 2)) / choice.across)
                shape: choice.shape
                title: modelData.label
                chosen: Config.v[choice.setting] === modelData.value
                onClicked: Daemon.set(choice.setting, modelData.value)
                Loader {
                    anchors.fill: parent
                    sourceComponent: choice.picture
                    onLoaded: {
                        item.value = tile.modelData.value;
                        item.busy = Qt.binding(() => tile.busy);
                    }
                }
            }
        }
    }
}
