// One setting from the list, drawn the right way for its type. Changes are
// saved right away.

import QtQuick
import qs.tokens
import qs.parts

Line {
    id: line
    required property string key
    readonly property var info: Pages.info(key) ?? { type: "", label: key, help: "" }

    title: info.label
    help: info.help ?? ""
    changed: Pages.changed(key)
    wide: info.type === "list" || info.type === "palette"
    onReset: save("reset", { key: key })

    function save(command, args) {
        Daemon.ask(command, args, (answer, error) => line.problem = error ?? "");
    }

    Control {
        info: line.info
        value: Config.v[line.key]
        room: line.width
        onPicked: value => line.save("set", { key: line.key, value: value })
    }

    Connections {
        target: Pages
        function onPointedAt(key) {
            if (key === line.key)
                line.pointOut();
        }
    }
}
