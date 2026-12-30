// The colours found in the wallpaper. Click one to build everything from it.

import QtQuick
import qs.tokens
import qs.parts

Line {
    id: line
    readonly property var info: Pages.info("colour.swatch") ?? ({})
    readonly property int chosen: Config.v["colour.swatch"] ?? 0
    title: info.label ?? ""
    help: qsTr("The first is the best match. The others are also in the picture.")
    changed: Pages.changed("colour.swatch")
    onReset: Daemon.ask("reset", { key: "colour.swatch" })

    Connections {
        target: Pages
        function onPointedAt(key) {
            if (key === "colour.swatch")
                line.pointOut();
        }
    }

    Row {
        id: row
        spacing: Theme.s2
        function choose(index) {
            Daemon.set("colour.swatch", index);
        }
        function focusOn(index) {
            repeater.itemAt(Math.max(0, Math.min(repeater.count - 1, index)))?.forceActiveFocus();
        }
        Repeater {
            id: repeater
            // Counting instead of using the colours keeps the focus when they change.
            model: (Daemon.palette.swatches ?? []).length
            Rectangle {
                id: swatch
                required property int index
                readonly property bool chosen: index === line.chosen
                property int focusReason: Qt.OtherFocusReason
                width: Theme.control + 4
                height: Theme.control
                radius: Theme.radiusField
                color: Daemon.palette.swatches?.[index] ?? "transparent"
                activeFocusOnTab: chosen
                onActiveFocusChanged: if (activeFocus && !mouse.pressed) focusReason = Qt.TabFocusReason
                Accessible.role: Accessible.RadioButton
                Accessible.name: qsTr("Colour %1, %2").arg(index + 1).arg(String(color))
                Accessible.checked: chosen
                Keys.onLeftPressed: row.focusOn(index - 1)
                Keys.onRightPressed: row.focusOn(index + 1)
                Keys.onReturnPressed: row.choose(index)
                Keys.onSpacePressed: row.choose(index)
                Rectangle {
                    visible: swatch.chosen
                    anchors { top: parent.bottom; topMargin: 3 }
                    width: parent.width
                    height: 2
                    color: Theme.tip
                }
                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onPressed: swatch.focusReason = Qt.MouseFocusReason
                    onClicked: row.choose(swatch.index)
                }
                Focus {}
            }
        }
    }
}
