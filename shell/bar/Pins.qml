// Your pinned apps, then other running apps after a gap.

import QtQuick
import Quickshell
import qs.tokens
import qs.parts

Item {
    id: root
    property string output: ""
    height: parent?.height ?? Theme.barHeight
    implicitWidth: row.width

    readonly property var saved: Config.v["pins.apps"] ?? []
    // Skip apps that aren't installed, and ones that are listed under two names.
    readonly property var pinned: {
        const seen = [];
        const list = [];
        for (const id of saved) {
            const entry = Apps.entry(id);
            if (entry && !seen.includes(entry.id)) {
                seen.push(entry.id);
                list.push(id);
            }
        }
        return list;
    }
    readonly property var running: {
        if (!(Config.v["pins.show_running"] ?? true))
            return [];
        const list = [];
        for (const w of Daemon.windows) {
            const known = pinned.some(id => Apps.windowsOf(id).some(other => other.id === w.id));
            if (w.app_id && !known && !list.includes(w.app_id))
                list.push(w.app_id);
        }
        return list;
    }

    // Icons near the pointer grow a bit.
    HoverHandler { id: pointer }
    function nearTo(item) {
        if (!pointer.hovered || !Theme.playful || !(Config.v["pins.magnify"] ?? true))
            return 0;
        return Math.max(0, 1 - Math.abs(item.x + item.width / 2 - pointer.point.position.x) / 62);
    }

    function pin(id, place) {
        const list = pinned.filter(other => !Apps.same(other, id));
        list.splice(place ?? list.length, 0, id);
        Daemon.set("pins.apps", list);
    }
    function unpin(id) {
        Daemon.set("pins.apps", pinned.filter(other => other !== id));
    }

    Row {
        id: row
        height: parent.height
        Repeater {
            model: ScriptModel { values: root.pinned }
            Pin {
                required property string modelData
                required property int index
                appId: modelData
                pinned: true
                output: root.output
                near: root.nearTo(this)
                onUnpin: root.unpin(modelData)
                onMoveTo: place => root.pin(modelData, Math.max(0, Math.min(root.pinned.length - 1, index + place)))
            }
        }
        Item {
            width: root.running.length > 0 && root.pinned.length > 0 ? Theme.s3 : 0
            height: 1
        }
        Repeater {
            model: ScriptModel { values: root.running }
            Pin {
                required property string modelData
                appId: modelData
                output: root.output
                near: root.nearTo(this)
                onPin: root.pin(modelData)
            }
        }
    }
    // Drop an app from the launcher anywhere here to pin it.
    DropArea {
        anchors.fill: parent
        keys: ["waxwing/launcher-app"]
        onDropped: event => root.pin(event.source.appId)
    }
}
