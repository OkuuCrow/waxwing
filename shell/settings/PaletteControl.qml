// The ready-made palettes, each drawn in its own colours.

import QtQuick
import qs.tokens
import qs.parts

Grid {
    id: grid
    property string value: ""
    property var palettes: []
    signal picked(string value)

    columns: Math.max(1, Math.floor(width / Math.round(190 * Theme.scale)))
    spacing: Theme.s2
    Component.onCompleted: Daemon.ask("palettes", {}, answer => grid.palettes = answer ?? [])

    function focusOn(index) {
        repeater.itemAt(Math.max(0, Math.min(palettes.length - 1, index)))?.forceActiveFocus();
    }

    Repeater {
        id: repeater
        model: grid.palettes
        Rectangle {
            id: card
            required property var modelData
            required property int index
            readonly property bool chosen: modelData.id === grid.value
            property int focusReason: Qt.OtherFocusReason
            width: Math.floor((grid.width - (grid.columns - 1) * grid.spacing) / grid.columns)
            height: names.height + Theme.s2 * 2
            radius: Theme.radiusButton
            color: modelData.ground
            // Without a line, a palette like the current one has no edge.
            border.width: 1
            border.color: modelData.line
            // Tab stops here once. The arrow keys do the rest.
            activeFocusOnTab: chosen || (index === 0 && !grid.palettes.some(one => one.id === grid.value))
            onActiveFocusChanged: if (activeFocus && !mouse.pressed) focusReason = Qt.TabFocusReason
            Accessible.role: Accessible.RadioButton
            Accessible.name: qsTr("%1 by %2").arg(modelData.name).arg(modelData.by)
            Accessible.checked: chosen
            Keys.onLeftPressed: grid.focusOn(index - 1)
            Keys.onRightPressed: grid.focusOn(index + 1)
            Keys.onUpPressed: grid.focusOn(index - grid.columns)
            Keys.onDownPressed: grid.focusOn(index + grid.columns)
            Keys.onReturnPressed: grid.picked(modelData.id)
            Keys.onSpacePressed: grid.picked(modelData.id)

            Rectangle {
                visible: card.chosen
                width: 3
                height: parent.height - 14
                radius: 1
                anchors.verticalCenter: parent.verticalCenter
                color: card.modelData.tip
            }
            Column {
                id: names
                anchors { left: parent.left; leftMargin: Theme.s3; right: colours.left; rightMargin: Theme.s2; verticalCenter: parent.verticalCenter }
                Label { width: parent.width; text: card.modelData.name; color: card.modelData.ink }
                Label { width: parent.width; text: card.modelData.by; color: card.modelData.ink_soft; small: true }
            }
            Row {
                id: colours
                spacing: 2
                anchors { right: parent.right; rightMargin: Theme.s3; verticalCenter: parent.verticalCenter }
                Repeater {
                    model: ["tip", "tail", "good", "raised"]
                    Rectangle {
                        required property string modelData
                        width: 9
                        height: 18
                        radius: 1
                        color: card.modelData[modelData]
                    }
                }
            }
            MouseArea {
                id: mouse
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onPressed: card.focusReason = Qt.MouseFocusReason
                onClicked: grid.picked(card.modelData.id)
            }
            Focus {}
        }
    }
}
