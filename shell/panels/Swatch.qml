// One of the colours found in the wallpaper.

import QtQuick
import qs.tokens
import qs.parts

Rectangle {
    id: swatch
    property bool chosen: false
    property int number: 1
    property int focusReason: Qt.OtherFocusReason
    signal clicked

    width: Math.round(22 * Math.max(1, Theme.scale * 0.9))
    height: width
    radius: Theme.radiusField
    activeFocusOnTab: true
    onActiveFocusChanged: if (activeFocus && !mouse.pressed) focusReason = Qt.TabFocusReason
    Accessible.role: Accessible.RadioButton
    Accessible.name: qsTr("Colour %1").arg(number)
    Accessible.checked: chosen
    Accessible.onPressAction: clicked()
    Keys.onReturnPressed: clicked()
    Keys.onSpacePressed: clicked()

    // A line under the one that's used.
    Rectangle {
        visible: swatch.chosen
        anchors { top: parent.bottom; topMargin: 2; horizontalCenter: parent.horizontalCenter }
        width: parent.width
        height: 2
        radius: 1
        color: Theme.ink
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        anchors.margins: -Theme.s1
        cursorShape: Qt.PointingHandCursor
        onPressed: swatch.focusReason = Qt.MouseFocusReason
        onClicked: swatch.clicked()
    }
    Focus {}
}
