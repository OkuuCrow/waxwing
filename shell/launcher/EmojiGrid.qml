// A grid of emoji. Arrows move in all four directions and Enter copies.

import QtQuick
import qs.tokens
import qs.parts
import "Match.js" as Match

Column {
    id: root
    property string text: ""
    property int current: 0
    property var found: []
    property int search: 0
    property bool pointerMoved: false
    signal done

    readonly property var chosen: found[current] ?? null
    readonly property int columns: 10

    // Shown before you type, after the ones you used lately.
    readonly property var common: [
        { text: "😀", name: "grinning face" }, { text: "😂", name: "face with tears of joy" }, { text: "🙂", name: "slightly smiling face" },
        { text: "😉", name: "winking face" }, { text: "😍", name: "smiling face with heart-eyes" }, { text: "😎", name: "smiling face with sunglasses" },
        { text: "🤔", name: "thinking face" }, { text: "😅", name: "grinning face with sweat" }, { text: "😭", name: "loudly crying face" },
        { text: "😡", name: "enraged face" }, { text: "😱", name: "face screaming in fear" }, { text: "🙄", name: "face with rolling eyes" },
        { text: "😴", name: "sleeping face" }, { text: "🥳", name: "partying face" }, { text: "👍", name: "thumbs up" },
        { text: "👎", name: "thumbs down" }, { text: "👋", name: "waving hand" }, { text: "👏", name: "clapping hands" },
        { text: "🙏", name: "folded hands" }, { text: "💪", name: "flexed biceps" }, { text: "❤️", name: "red heart" },
        { text: "💔", name: "broken heart" }, { text: "🔥", name: "fire" }, { text: "✨", name: "sparkles" },
        { text: "🎉", name: "party popper" }, { text: "✅", name: "check mark button" }, { text: "❌", name: "cross mark" },
        { text: "⚠️", name: "warning" }, { text: "👀", name: "eyes" }, { text: "💯", name: "hundred points" }
    ]
    property var recent: []

    Component.onCompleted: {
        // Used emoji are counted with the apps, as "emoji 😀 grinning face".
        Daemon.ask("usage", {}, answer => {
            const used = Object.entries(answer ?? {}).filter(one => one[0].startsWith("emoji "));
            used.sort((a, b) => b[1] - a[1]);
            root.recent = used.slice(0, root.columns).map(one => {
                const words = one[0].split(" ");
                return { text: words[1], name: words.slice(2).join(" ") };
            });
            root.refresh();
        });
        refresh();
    }
    onTextChanged: refresh()

    function refresh() {
        search += 1;
        pointerMoved = false;
        const typed = text.trim();
        if (typed === "") {
            const used = recent.map(one => one.text);
            found = recent.concat(common.filter(one => !used.includes(one.text)));
            current = 0;
            return;
        }
        const mine = search;
        Daemon.ask("emoji", { text: typed }, answer => {
            if (mine !== root.search)
                return;
            root.found = (answer ?? []).map(one => ({ text: one.text, name: Match.tidyName(one.name) }));
            root.current = 0;
        });
    }
    function copy(one) {
        if (!one)
            return;
        Daemon.ask("copy", { text: one.text });
        Daemon.ask("usage.add", { id: "emoji " + one.text + " " + one.name });
        done();
    }
    function move(steps) {
        const next = current + steps;
        if (next >= 0 && next < found.length)
            current = next;
        grid.positionViewAtIndex(current, GridView.Contain);
    }
    function press(event) {
        switch (event.key) {
        case Qt.Key_Right: move(1); return true;
        case Qt.Key_Left: move(-1); return true;
        case Qt.Key_Down: move(columns); return true;
        case Qt.Key_Up: move(-columns); return true;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            copy(chosen);
            return true;
        }
        return false;
    }

    GridView {
        id: grid
        width: parent.width
        height: Math.min(contentHeight, cellHeight * 5)
        visible: root.found.length > 0
        cellWidth: Math.floor(width / root.columns)
        cellHeight: Math.round(Theme.textHeading * 2.6)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        currentIndex: -1
        HoverHandler { onPointChanged: if (point.velocity.x !== 0 || point.velocity.y !== 0) root.pointerMoved = true }
        model: root.found
        delegate: Rectangle {
            id: cell
            required property var modelData
            required property int index
            width: grid.cellWidth
            height: grid.cellHeight
            radius: Theme.radiusButton
            color: index === root.current ? Theme.raised : "transparent"
            Accessible.role: Accessible.Button
            Accessible.name: modelData.name
            Label {
                anchors.centerIn: parent
                text: cell.modelData.text
                font.pixelSize: Math.round(Theme.textHeading * 1.4)
            }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: if (root.pointerMoved) root.current = cell.index
                onClicked: root.copy(cell.modelData)
            }
        }
    }
    Label {
        visible: root.chosen !== null
        width: parent.width
        leftPadding: Theme.s2
        rightPadding: Theme.s2
        topPadding: Theme.s2
        bottomPadding: Theme.s1
        text: root.chosen?.name ?? ""
        soft: true
    }
    Empty {
        visible: root.found.length === 0
        width: parent.width
        text: qsTr("No emoji called that.")
    }
}
