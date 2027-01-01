// One result in the launcher. Apps can be dragged from here to the bar.

import QtQuick
import qs.tokens
import qs.parts

ListItem {
    id: item
    property var row: ({})
    readonly property bool isApp: (row.appId ?? "") !== ""
    signal dragging(bool on)

    // The list draws the plate behind the chosen one.
    color: hovered && !selected ? Qt.alpha(Theme.raised, 0.5) : "transparent"
    readonly property var hues: ({ calculator: 1, clock: 1, folder: 3, file: 3, window: 2, workspace: 2, settings: 4, power: 0, lock: 0 })
    tint: Theme.hue(hues[icon] ?? 2)

    property real late: 0
    transform: Translate { x: item.late * -26 }
    opacity: 1 - item.late
    function enter(place) {
        wait.duration = Theme.ms(28 * place);
        coming.restart();
    }
    SequentialAnimation {
        id: coming
        PropertyAction { target: item; property: "late"; value: 1 }
        PauseAnimation { id: wait }
        NumberAnimation { target: item; property: "late"; to: 0; duration: Theme.ms(260); easing.type: Easing.OutCubic }
    }

    title: row.title ?? ""
    icon: row.icon ?? ""
    image: row.image ?? ""
    emoji: row.emoji ?? ""
    implicitHeight: Theme.control + Theme.s2
    activeFocusOnTab: false

    Label {
        anchors.verticalCenter: parent.verticalCenter
        // Leave most of the room for the name.
        width: Math.min(implicitWidth, item.width * 0.42)
        text: item.row.detail ?? ""
        soft: !item.selected
        elide: Text.ElideMiddle
    }
    Label {
        visible: item.selected && (item.row.more ?? []).length > 0
        anchors.verticalCenter: parent.verticalCenter
        leftPadding: Theme.s2
        text: qsTr("Tab for more")
        small: true
    }

    // The bar is another window, so this has to be a real drag and drop.
    // The bar's pins look for "waxwing/launcher-app".
    Item {
        id: carried
        parent: item
        property string appId: item.row.appId ?? ""
        Drag.active: drag.active
        Drag.dragType: Drag.Automatic
        Drag.keys: ["waxwing/launcher-app"]
        Drag.mimeData: ({ "waxwing/launcher-app": appId })
        Drag.supportedActions: Qt.CopyAction
        Drag.imageSource: item.row.image ?? ""
        Drag.imageSourceSize: Qt.size(32, 32)
        Drag.onDragStarted: item.dragging(true)
        Drag.onDragFinished: item.dragging(false)
    }
    DragHandler {
        id: drag
        parent: item
        target: null
        enabled: item.isApp
    }
}
