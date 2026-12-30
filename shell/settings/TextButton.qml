// A button that's only small underlined words, for actions that shouldn't
// stand out.

import QtQuick
import qs.tokens
import qs.parts

Rectangle {
    id: button
    property string text: ""
    property string label: text
    property int focusReason: Qt.OtherFocusReason
    signal clicked

    implicitWidth: words.implicitWidth + 6
    implicitHeight: words.implicitHeight + 2
    radius: Theme.radiusField
    color: "transparent"
    activeFocusOnTab: true
    onActiveFocusChanged: if (activeFocus && !mouse.pressed) focusReason = Qt.TabFocusReason
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.onPressAction: clicked()
    Keys.onReturnPressed: clicked()
    Keys.onSpacePressed: clicked()

    Label {
        id: words
        anchors.centerIn: parent
        text: button.text
        small: true
        soft: !mouse.containsMouse
        font.underline: true
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        anchors.margins: -4
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: button.focusReason = Qt.MouseFocusReason
        onClicked: button.clicked()
    }
    Focus {}
}
