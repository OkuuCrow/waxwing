// The names of all pages. Tab stops here once, and Up and Down change page.

import QtQuick
import qs.tokens
import qs.parts

Column {
    id: list
    signal show(var item)
    bottomPadding: Theme.s2
    // Text size and gaps are only right a moment after starting.
    onHeightChanged: {
        const chosen = repeater.itemAt(Pages.all.findIndex(page => page.id === Pages.current));
        if (chosen)
            Qt.callLater(() => list.show(chosen));
    }

    function focusCurrent() {
        repeater.itemAt(Pages.all.findIndex(page => page.id === Pages.current))?.item.forceActiveFocus();
    }
    function step(by) {
        const next = Pages.all[Pages.all.findIndex(page => page.id === Pages.current) + by];
        if (!next)
            return;
        Pages.open(next.id);
        focusCurrent();
    }

    Repeater {
        id: repeater
        model: Pages.all
        Item {
            id: slot
            required property var modelData
            required property int index
            readonly property alias item: row
            readonly property bool chosen: Pages.current === modelData.id
            // A gap between groups is enough to tell them apart.
            readonly property int gap: index > 0 && Pages.all[index - 1].group !== modelData.group ? Theme.s3 : 0
            width: list.width
            height: row.height + gap
            onChosenChanged: if (chosen) list.show(slot)

            ListItem {
                id: row
                y: slot.gap
                width: parent.width
                height: Math.round(Theme.control * 0.94)
                title: slot.modelData.title
                icon: Theme.lively > 0 ? slot.modelData.icon : ""
                tint: slot.chosen ? Theme.tip : Theme.hue(slot.modelData.group - 1)
                marked: slot.chosen
                selected: slot.chosen
                activeFocusOnTab: slot.chosen
                Accessible.description: slot.chosen ? qsTr("Open") : ""
                onClicked: Pages.open(slot.modelData.id)
                Keys.onUpPressed: list.step(-1)
                Keys.onDownPressed: list.step(1)
                // Something on this page isn't the way it came.
                Rectangle {
                    visible: Pages.changedOn(slot.modelData.id).length > 0
                    width: 5
                    height: 5
                    radius: 2.5
                    color: Theme.inkSoft
                    Accessible.role: Accessible.StaticText
                    Accessible.name: qsTr("Changed")
                }
            }
        }
    }
}
