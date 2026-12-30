// An on/off switch. Only the end of it gets the accent colour.

import QtQuick
import qs.tokens

Rectangle {
    id: toggle
    property bool on: false
    property string label: ""
    property int focusReason: Qt.OtherFocusReason
    signal toggled(bool on)

    implicitWidth: 38
    implicitHeight: 20
    radius: Theme.radiusField
    color: Theme.raised
    border.width: 1
    border.color: on ? Theme.inkSoft : Theme.line
    activeFocusOnTab: true
    onActiveFocusChanged: if (activeFocus) focusReason = Qt.TabFocusReason

    Accessible.role: Accessible.CheckBox
    Accessible.name: label
    Accessible.checked: on
    Accessible.onToggleAction: toggled(!on)
    Keys.onSpacePressed: toggled(!on)
    Keys.onReturnPressed: toggled(!on)

    Rectangle {
        width: 14
        height: 14
        radius: 2
        y: 3
        x: toggle.on ? parent.width - width - 3 : 3
        color: toggle.on ? Theme.tip : Theme.inkSoft
        Behavior on x { NumberAnimation { duration: Theme.quick; easing.type: Easing.OutCubic } }
    }
    MouseArea {
        anchors.fill: parent
        anchors.margins: -6
        cursorShape: Qt.PointingHandCursor
        onClicked: toggle.toggled(!toggle.on)
    }
    Focus {}
}
