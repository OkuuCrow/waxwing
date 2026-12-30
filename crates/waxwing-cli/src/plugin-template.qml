// A small widget for the Waxwing bar. It counts your clicks.
// Change anything you like, then turn the plugin off and on to see it.
import QtQuick

Item {
    id: widget

    property int clicks: 0

    // The bar puts its colours in here, like theme.ink for text and
    // theme.tip for something that's active.
    property var theme: null

    // The bar reads this to know how much room to leave.
    implicitWidth: label.implicitWidth + 16

    // Used when there's no theme, for example when you test this file alone.
    SystemPalette {
        id: system
    }

    Text {
        id: label
        anchors.centerIn: parent
        text: widget.clicks === 0 ? "Click me" : widget.clicks + " clicks"
        color: widget.theme ? widget.theme.ink : system.windowText
    }

    MouseArea {
        anchors.fill: parent
        onClicked: widget.clicks += 1
    }
}
