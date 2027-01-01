// An on/off switch. The knob gets wider while you press it, and hops over to
// the other side.

import QtQuick
import qs.tokens

Rectangle {
    id: toggle
    property bool on: false
    property string label: ""
    property int focusReason: Qt.OtherFocusReason
    signal toggled(bool on)

    implicitWidth: 40
    implicitHeight: 22
    radius: Math.min(height / 2, Theme.radiusButton + 2)
    color: on && Theme.lively > 0 ? Theme.tip : Theme.raised
    border.width: on && Theme.lively > 0 ? 0 : 1
    border.color: on ? Theme.inkSoft : Theme.line
    activeFocusOnTab: true
    onActiveFocusChanged: if (activeFocus) focusReason = Qt.TabFocusReason
    Behavior on color { ColorAnimation { duration: Theme.quick } }

    Accessible.role: Accessible.CheckBox
    Accessible.name: label
    Accessible.checked: on
    Accessible.onToggleAction: toggled(!on)
    Keys.onSpacePressed: toggled(!on)
    Keys.onReturnPressed: toggled(!on)

    Rectangle {
        width: mouse.pressed ? 20 : 16
        height: 16
        radius: Math.min(height / 2, Theme.radiusButton)
        y: 3
        x: toggle.on ? parent.width - width - 3 : 3
        color: toggle.on ? (Theme.lively > 0 ? Theme.tipInk : Theme.tip) : Theme.inkSoft
        Behavior on x { NumberAnimation { duration: Theme.open; easing.type: Theme.curve; easing.overshoot: 1.6 } }
        Behavior on width { NumberAnimation { duration: Theme.quick } }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        anchors.margins: -6
        cursorShape: Qt.PointingHandCursor
        onClicked: toggle.toggled(!toggle.on)
    }
    Focus {}
}
