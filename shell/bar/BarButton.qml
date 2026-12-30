// What every clickable thing on the bar is made of. If "panel" is set, a
// click opens that panel under it.

import QtQuick
import Quickshell
import qs.tokens
import qs.parts

Rectangle {
    id: button
    property string output: ""
    property string panel: ""
    property string tip: ""
    property int pad: Theme.s2
    property bool open: panel !== "" && Shell.panel === panel && Shell.panelScreen === output
    default property alias content: holder.data
    readonly property alias hovered: mouse.containsMouse
    signal clicked
    signal rightClicked
    signal middleClicked
    signal scrolled(int steps)

    height: parent?.height ?? Theme.barHeight
    implicitWidth: holder.childrenRect.width + pad * 2
    color: open ? Theme.raised : hovered ? Qt.alpha(Theme.raised, 0.6) : "transparent"
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: tip
    Accessible.onPressAction: press()
    Keys.onReturnPressed: press()
    Keys.onSpacePressed: press()

    function press() {
        if (panel !== "")
            Shell.toggle(panel, output);
        clicked();
    }

    // Tell the panel where to hang from.
    function register() {
        if (panel !== "" && output !== "")
            Shell.anchors[output + "/" + panel] = button;
    }
    onOutputChanged: register()
    onPanelChanged: register()

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        property real turned: 0
        onClicked: event => {
            if (event.button === Qt.RightButton)
                button.rightClicked();
            else if (event.button === Qt.MiddleButton)
                button.middleClicked();
            else
                button.press();
        }
        onWheel: event => {
            turned += event.angleDelta.y;
            if (Math.abs(turned) >= 120) {
                button.scrolled(turned > 0 ? 1 : -1);
                turned = 0;
            }
        }
    }
    Item {
        id: holder
        x: button.pad
        width: childrenRect.width
        height: parent.height
    }
    Rectangle {
        visible: button.activeFocus
        anchors.fill: parent
        anchors.margins: 2
        color: "transparent"
        border.width: 2
        border.color: Theme.ink
        radius: Theme.radiusField
    }
    Tooltip {
        text: button.tip
        show: mouse.containsMouse && Shell.panel === "" && button.tip !== ""
        target: button
    }
}
