// A square button with only an icon. "label" is read out by screen readers.

import QtQuick
import qs.tokens

Btn {
    property string label: ""
    property bool active: false
    flat: true
    implicitWidth: implicitHeight
    Accessible.name: label
    // A short line under it means it's switched on.
    Rectangle {
        visible: parent.active
        anchors { bottom: parent.bottom; bottomMargin: 3; horizontalCenter: parent.horizontalCenter }
        width: 12
        height: 2
        radius: 1
        color: Theme.tip
    }
}
