// A small on/off button. A short line of colour on its edge means it's on.

import QtQuick
import qs.tokens
import qs.parts

Btn {
    id: button
    property bool on: false
    flat: !on
    alignLeft: true
    Accessible.role: Accessible.CheckBox
    Accessible.checked: on
    contentColor: on ? Theme.ink : Theme.inkSoft
    Rectangle {
        visible: button.on
        width: 3
        height: parent.height - 14
        radius: 1
        color: Theme.tip
        anchors { left: parent.left; leftMargin: 4; verticalCenter: parent.verticalCenter }
    }
}
