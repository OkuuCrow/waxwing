// The window with every shortcut, in columns, with a search box.

import QtQuick
import Quickshell
import Quickshell.Io
import qs.tokens
import qs.parts
import qs.session
import "Binds.js" as Binds
import "ActionNames.js" as ActionNames

Dialog {
    id: dialog
    title: qsTr("Keyboard shortcuts")
    readonly property int columnWidth: Math.round(380 * Theme.scale)
    readonly property int columns: Math.max(1, Math.min(3, Math.floor((width - Theme.s4 * 4) / columnWidth)))
    boxWidth: columnWidth * columns + Theme.s4 * 2

    onShownChanged: if (shown) search.focusNow()

    FileView {
        id: file
        path: Daemon.hello.share ? Daemon.hello.share + "/data/binds.kdl" : ""
        blockLoading: true
    }

    // ---- Your own shortcuts from Settings. They win over ours.
    readonly property var own: (Config.v["windows.shortcuts"] ?? []).filter(s => s.keys && s.run).map(s => ({
        keys: [s.keys.replace(/ /g, "")],
        action: s.run,
        title: s.name || s.run
    }))
    readonly property var groups: {
        const niri = Daemon.hello.niri;
        const old = niri[0] < 26 || (niri[0] === 26 && niri[1] < 12);
        const taken = own.map(row => row.keys[0].toLowerCase());
        const skip = (note, keys) => (old && (note.includes("26.12") || note.includes("tap-super")))
            || (note.includes("tap-super") && !Config.v["windows.tap_super"])
            || taken.includes(keys.toLowerCase());
        const list = Binds.read(file.text(), skip);
        if (own.length > 0)
            list.unshift({ name: qsTr("Yours"), rows: own });
        return list;
    }

    // ---- Only what matches the search. "super shift e" works too.
    readonly property var found: {
        const words = search.text.toLowerCase().split(/\s+/).filter(word => word);
        const matches = row => {
            const keys = row.keys.map(k => Binds.caps(k).join(" ")).join(" ");
            const text = (ActionNames.name(row) + " " + keys).toLowerCase();
            return words.every(word => text.includes(word));
        };
        return groups.map(group => ({ name: group.name, rows: group.rows.filter(matches) })).filter(group => group.rows.length > 0);
    }

    // Puts the groups in columns of about the same height, in order.
    readonly property var laidOut: {
        const size = group => group.rows.length + 2;
        const total = found.reduce((sum, group) => sum + size(group), 0);
        const result = Array.from({ length: columns }, () => []);
        let place = 0;
        let used = 0;
        for (const group of found) {
            // Go to the next column if this group's middle belongs there.
            while (place < columns - 1 && used + size(group) / 2 > total / columns * (place + 1))
                place += 1;
            result[place].push(group);
            used += size(group);
        }
        return result;
    }

    Item {
        width: parent.width
        height: search.height
        Label {
            text: qsTr("Keyboard shortcuts")
            heading: true
            anchors.verticalCenter: parent.verticalCenter
        }
        Field {
            id: search
            anchors.right: parent.right
            width: Math.min(parent.width / 2, Math.round(260 * Theme.scale))
            hint: qsTr("Search")
        }
    }
    ScrollBox {
        id: scroll
        y: search.height + Theme.s4
        width: parent.width
        // Stays the same size while you search, so the box doesn't jump.
        height: Math.min(dialog.room - y, Math.max(contentHeight, tallest))
        property real tallest: 0
        onContentHeightChanged: tallest = Math.max(tallest, contentHeight)

        Row {
            width: parent.width
            spacing: Theme.s4 * 1.5
            Repeater {
                model: dialog.laidOut
                Column {
                    id: column
                    required property var modelData
                    width: (scroll.width - Theme.s2 - Theme.s4 * 1.5 * (dialog.columns - 1)) / dialog.columns
                    spacing: Theme.s4
                    Repeater {
                        model: column.modelData
                        KeyGroup {
                            required property var modelData
                            width: column.width
                            name: modelData.name
                            rows: modelData.rows
                        }
                    }
                }
            }
        }
        Empty {
            width: parent.width
            visible: dialog.found.length === 0
            text: qsTr("No shortcut for that.")
        }
    }
    // The arrow keys scroll, since the search box doesn't need them.
    Connections {
        target: search
        function onKeyPressed(event) {
            const step = { [Qt.Key_Down]: 60, [Qt.Key_Up]: -60, [Qt.Key_PageDown]: scroll.height, [Qt.Key_PageUp]: -scroll.height }[event.key];
            if (step)
                scroll.contentY = Math.max(0, Math.min(scroll.contentHeight - scroll.height, scroll.contentY + step));
        }
    }
}
