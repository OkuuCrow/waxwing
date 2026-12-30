// Up, down and remove, for one thing in a list.

import QtQuick
import qs.tokens
import qs.parts

Row {
    id: buttons
    property string name: ""           // for screen readers
    property bool first: false
    property bool last: false
    property bool canMove: true
    // The Repeater these are in and the place in it, so the keyboard can stay
    // with the thing you're moving. Each row needs a "buttons" property.
    property var rows: null
    property int place: 0
    signal moved(int by)
    signal removed

    function move(by) {
        const usingKeys = upButton.activeFocus || downButton.activeFocus;
        moved(by);
        if (usingKeys && rows)
            rows.itemAt(place + by)?.buttons.takeFocus(by);
    }
    function takeFocus(by) {
        const same = by < 0 ? upButton : downButton;
        const other = by < 0 ? downButton : upButton;
        (same.enabled ? same : other).forceActiveFocus();
    }

    IconButton {
        id: upButton
        visible: buttons.canMove
        icon: "chevron-up"
        label: qsTr("Move %1 up").arg(buttons.name)
        enabled: !buttons.first
        onClicked: buttons.move(-1)
    }
    IconButton {
        id: downButton
        visible: buttons.canMove
        icon: "chevron-down"
        label: qsTr("Move %1 down").arg(buttons.name)
        enabled: !buttons.last
        onClicked: buttons.move(1)
    }
    IconButton {
        icon: "close"
        label: qsTr("Remove %1").arg(buttons.name)
        onClicked: buttons.removed()
    }
}
