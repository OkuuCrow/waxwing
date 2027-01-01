// A button. primary is for the main choice, danger for things you can't undo.

import QtQuick
import qs.tokens

Rectangle {
    id: button
    property string text: ""
    property string icon: ""
    property bool primary: false
    property bool danger: false
    property bool flat: false
    property bool alignLeft: false
    property bool enabled: true
    property int focusReason: Qt.OtherFocusReason
    signal clicked

    implicitWidth: content.implicitWidth + (text ? Theme.s3 * 2 : Theme.s2 * 2)
    implicitHeight: Theme.control
    radius: Theme.radiusButton
    opacity: enabled ? 1 : 0.45
    // It gives in a bit when you press it.
    scale: mouse.pressed ? 0.95 : 1
    Behavior on scale { NumberAnimation { duration: Theme.quick; easing.type: Theme.curve; easing.overshoot: 3 } }
    Behavior on color { ColorAnimation { duration: Theme.ms(90) } }
    property color iconColor: contentColor
    activeFocusOnTab: enabled
    onActiveFocusChanged: if (activeFocus && !mouse.pressed) focusReason = Qt.TabFocusReason
    color: {
        if (primary)
            return mouse.containsMouse ? Qt.lighter(Theme.tip, 1.08) : Theme.tip;
        if (mouse.containsMouse && enabled)
            return Theme.dark ? Qt.lighter(Theme.raised, 1.18) : Qt.darker(Theme.raised, 1.06);
        return flat ? "transparent" : Theme.raised;
    }
    property color contentColor: primary ? Theme.tipInk : danger ? Theme.hot : Theme.ink

    Accessible.role: Accessible.Button
    Accessible.name: text || icon
    Accessible.onPressAction: if (enabled) clicked()
    // Holding the key down shouldn't press it again and again.
    Keys.onReturnPressed: event => { if (enabled && !event.isAutoRepeat) clicked(); }
    Keys.onSpacePressed: event => { if (enabled && !event.isAutoRepeat) clicked(); }

    Row {
        id: content
        anchors.verticalCenter: parent.verticalCenter
        x: button.alignLeft ? Theme.s3 + 4 : Math.round((parent.width - width) / 2)
        spacing: Theme.s2
        Icon {
            visible: button.icon !== ""
            name: button.icon
            color: button.iconColor
            anchors.verticalCenter: parent.verticalCenter
        }
        Label {
            visible: button.text !== ""
            text: button.text
            color: button.contentColor
            bold: button.primary
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: button.enabled
        cursorShape: Qt.PointingHandCursor
        onPressed: button.focusReason = Qt.MouseFocusReason
        onClicked: button.clicked()
    }
    Focus {}
}
