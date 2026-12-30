// The bar on one monitor, when it should be different from the others.
// It's saved like this: bar.monitor = { "DP-1" = { height = 40 } }

import QtQuick
import qs.tokens
import qs.parts

Column {
    id: monitor
    property string output: ""
    property bool open: false
    readonly property var changes: Config.v["bar.monitor"]?.[output] ?? {}
    readonly property int count: Object.keys(changes).length
    readonly property bool ownWidgets: changes.left !== undefined

    // Saves some changes. undefined means "same as the others again".
    function save(changed) {
        const all = Object.assign({}, Config.v["bar.monitor"] ?? {});
        const mine = Object.assign({}, changes, changed);
        for (const name in mine) {
            if (mine[name] === undefined)
                delete mine[name];
        }
        if (Object.keys(mine).length === 0)
            delete all[output];
        else
            all[output] = mine;
        Daemon.set("bar.monitor", all);
    }

    ListItem {
        x: -Theme.s2 - 2
        width: parent.width + Theme.s2 * 2 + 2
        title: Screens.title(monitor.output)
        detail: monitor.count === 0 ? qsTr("Same as the others") : monitor.count === 1 ? qsTr("1 thing is different") : qsTr("%1 things are different").arg(monitor.count)
        onClicked: monitor.open = !monitor.open
        Icon {
            name: monitor.open ? "chevron-up" : "chevron-down"
            color: Theme.inkSoft
        }
    }
    Loader {
        active: monitor.open
        visible: active
        x: Theme.s4
        width: parent.width - x
        sourceComponent: Column {
            id: lines
            Repeater {
                model: ["edge", "height", "auto_hide"]
                Line {
                    id: line
                    required property string modelData
                    readonly property var info: Pages.info("bar." + modelData) ?? ({ type: "" })
                    width: lines.width
                    title: info.label ?? ""
                    changed: monitor.changes[modelData] !== undefined
                    onReset: monitor.save({ [modelData]: undefined })
                    Control {
                        info: line.info
                        value: monitor.changes[line.modelData] ?? Config.v["bar." + line.modelData]
                        room: line.width
                        onPicked: value => monitor.save({ [line.modelData]: value })
                    }
                }
            }
            Line {
                width: lines.width
                title: qsTr("Its own widgets")
                Toggle {
                    label: qsTr("Its own widgets")
                    on: monitor.ownWidgets
                    onToggled: on => monitor.save({
                        left: on ? Array.from(Config.v["bar.left"]) : undefined,
                        center: on ? Array.from(Config.v["bar.center"]) : undefined,
                        right: on ? Array.from(Config.v["bar.right"]) : undefined
                    })
                }
            }
            WidgetLists {
                visible: monitor.ownWidgets
                width: lines.width
                custom: monitor.ownWidgets ? monitor.changes : null
                onEdited: lists => monitor.save(lists)
            }
        }
    }
}
