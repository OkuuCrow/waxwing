// The apps that are pinned on the bar.

import QtQuick
import Quickshell
import qs.tokens
import qs.parts

Column {
    id: page
    readonly property var pins: Config.v["pins.apps"] ?? []
    property bool adding: false

    function save(pins) {
        Daemon.set("pins.apps", pins);
    }
    function move(index, by) {
        const copy = Array.from(pins);
        copy.splice(index + by, 0, copy.splice(index, 1)[0]);
        save(copy);
    }

    Line {
        width: parent.width
        wide: true
        title: qsTr("On the bar")
        help: qsTr("Super+Alt+1 to 9 opens them in this order. Apps that aren't installed are skipped.")
        changed: Pages.changed("pins.apps")
        onReset: Daemon.ask("reset", { key: "pins.apps" })
    }
    Repeater {
        id: repeater
        model: ScriptModel { values: Helpers.count(page.pins.length) }
        ListItem {
            id: item
            readonly property alias buttons: moveButtons
            required property int index
            readonly property string appId: page.pins[index] ?? ""
            readonly property bool installed: Apps.entry(appId) !== null
            x: -Theme.s2
            width: page.width + Theme.s2 * 2
            clickable: false
            opacity: installed ? 1 : 0.6
            image: Apps.icon(appId)
            title: Apps.name(appId)
            detail: installed ? "" : qsTr("Not installed")
            MoveButtons {
                id: moveButtons
                rows: repeater
                place: item.index
                name: item.title
                first: item.index === 0
                last: item.index === page.pins.length - 1
                onMoved: by => page.move(item.index, by)
                onRemoved: page.save(page.pins.filter((id, i) => i !== item.index))
            }
        }
    }
    Label {
        visible: page.pins.length === 0
        text: qsTr("Nothing is pinned.")
        soft: true
        height: Theme.control
    }
    Item {
        width: parent.width
        height: Theme.control + Theme.s3 * 2
        Btn {
            y: Theme.s2
            text: page.adding ? qsTr("Done adding") : qsTr("Add an app")
            icon: page.adding ? "check" : "plus"
            onClicked: page.adding = !page.adding
        }
    }
    Loader {
        active: page.adding
        visible: active
        width: parent.width
        sourceComponent: AppChooser {
            skip: page.pins
            onChosen: entry => page.save(page.pins.concat([entry.id]))
        }
    }
    SettingLines {
        width: parent.width
        keys: ["pins.icon_size", "pins.show_running"]
    }
}
