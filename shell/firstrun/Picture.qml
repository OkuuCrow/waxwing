// One wallpaper to choose. A line under it marks the one you have.

import QtQuick
import qs.tokens
import qs.parts

Item {
    id: picture
    property string path: ""
    property string name: ""
    property bool chosen: false
    property int radius: Theme.radiusField
    property int focusReason: Qt.OtherFocusReason
    signal picked
    signal pointed(bool inside)

    activeFocusOnTab: true
    onActiveFocusChanged: {
        if (activeFocus && !mouse.pressed)
            focusReason = Qt.TabFocusReason;
        pointed(activeFocus);
    }
    Accessible.role: Accessible.RadioButton
    Accessible.name: name
    Accessible.checked: chosen
    Keys.onReturnPressed: picked()
    Keys.onSpacePressed: picked()

    // The daemon makes a small copy, so this doesn't load the full picture.
    property string small: ""
    onPathChanged: Daemon.ask("wallpaper.preview", { path: path }, answer => small = answer ?? "")

    Rectangle {
        anchors.fill: parent
        anchors.bottomMargin: Theme.s2
        color: Theme.raised
        Image {
            anchors.fill: parent
            source: picture.small ? "file://" + picture.small : ""
            sourceSize: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
    }
    Rectangle {
        visible: picture.chosen
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 2
        width: parent.width
        height: 2
        color: Theme.tip
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onContainsMouseChanged: picture.pointed(containsMouse)
        onPressed: picture.focusReason = Qt.MouseFocusReason
        onClicked: picture.picked()
    }
    Focus {}
}
