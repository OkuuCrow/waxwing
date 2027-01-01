// One line in a list: a picture, a title, a smaller line, and room for
// buttons on the right.

import QtQuick
import qs.tokens

Rectangle {
    id: item
    property string title: ""
    property string detail: ""
    property string icon: ""
    property string image: ""
    property string emoji: ""          // or an emoji where the icon goes
    property bool marked: false        // the chosen one
    property bool selected: false      // the one the arrow keys are on
    property bool clickable: true
    property int focusReason: Qt.OtherFocusReason
    default property alias extras: right.data
    readonly property alias hovered: mouse.containsMouse
    signal clicked
    signal rightClicked

    implicitWidth: 240
    implicitHeight: Math.max(Theme.control + 2, words.implicitHeight + Theme.s2 * 1.5)
    radius: Theme.radiusButton
    Behavior on color { ColorAnimation { duration: Theme.ms(80) } }
    // The colour of the icon. Lists can give every line its own.
    property color tint: Theme.inkSoft
    color: (hovered && clickable) || selected ? (Theme.dark ? Qt.lighter(Theme.raised, selected ? 1.12 : 1.0) : Qt.darker(Theme.raised, selected ? 1.05 : 1.0)) : "transparent"
    activeFocusOnTab: clickable
    onActiveFocusChanged: if (activeFocus && !mouse.pressed) focusReason = Qt.TabFocusReason
    Accessible.role: Accessible.ListItem
    Accessible.name: title + (detail ? ", " + detail : "")
    Accessible.onPressAction: clicked()
    Keys.onReturnPressed: clicked()
    Keys.onSpacePressed: clicked()

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: item.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onPressed: item.focusReason = Qt.MouseFocusReason
        onClicked: event => event.button === Qt.RightButton ? item.rightClicked() : item.clicked()
    }
    Rectangle {
        visible: item.marked
        width: 3
        height: parent.height - 14
        radius: 1
        color: Theme.tip
        anchors.verticalCenter: parent.verticalCenter
    }
    Icon {
        id: symbol
        visible: item.icon !== ""
        name: item.icon
        color: item.tint
        scale: item.hovered && Theme.playful && item.clickable ? 1.15 : 1
        Behavior on scale { NumberAnimation { duration: Theme.quick; easing.type: Theme.curve; easing.overshoot: 4 } }
        // In the middle of the space a picture would take, so names line up
        // in lists that have both.
        anchors { left: parent.left; leftMargin: Theme.s2 + (picture.width - width) / 2; verticalCenter: parent.verticalCenter }
    }
    Label {
        visible: item.emoji !== ""
        text: item.emoji
        font.pixelSize: Theme.icon
        anchors { horizontalCenter: picture.horizontalCenter; verticalCenter: parent.verticalCenter }
    }
    Image {
        id: picture
        visible: item.image !== ""
        source: item.image
        width: 22
        height: 22
        sourceSize: Qt.size(44, 44)
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        anchors { left: parent.left; leftMargin: Theme.s2; verticalCenter: parent.verticalCenter }
    }
    Column {
        id: words
        anchors {
            left: picture.visible || symbol.visible || item.emoji !== "" ? picture.right : parent.left
            leftMargin: Theme.s2 + 2
            right: right.left
            rightMargin: Theme.s2
            verticalCenter: parent.verticalCenter
        }
        Label {
            width: parent.width
            text: item.title
        }
        Label {
            width: parent.width
            visible: item.detail !== ""
            text: item.detail
            soft: true
            small: true
        }
    }
    Row {
        id: right
        spacing: Theme.s1
        anchors { right: parent.right; rightMargin: Theme.s2; verticalCenter: parent.verticalCenter }
    }
    Focus {}
}
