// One small picture in the wallpaper panel. It asks for its preview when it
// comes into view.

import QtQuick
import Quickshell.Widgets
import qs.tokens
import qs.parts

Item {
    id: tile
    property var picture: ({})
    property bool current: false
    property bool selected: false
    signal clicked

    Accessible.role: Accessible.Button
    Accessible.name: (picture.name ?? "") + (picture.by ? ", " + picture.by : "")
    Accessible.onPressAction: clicked()

    Component.onCompleted: {
        const tile_ = tile;
        Daemon.ask("wallpaper.preview", { path: picture.path }, (small, problem) => {
            // It may have scrolled away before the answer came.
            if (!tile_)
                return;
            if (small)
                image.source = Apps.fileUrl(small);
            else
                broken.visible = true;
        });
    }

    scale: mouse.pressed ? 0.95 : mouse.containsMouse || selected ? 1.04 : 1
    z: scale > 1 ? 1 : 0
    Behavior on scale { NumberAnimation { duration: Theme.quick; easing.type: Theme.curve; easing.overshoot: 3 } }

    ClippingRectangle {
        id: frame
        width: parent.width - Theme.s2
        height: Math.round(width * 0.6)
        radius: Theme.radiusButton
        color: Theme.raised
        Image {
            id: image
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
        Icon {
            id: broken
            visible: false
            anchors.centerIn: parent
            name: "image"
            color: Theme.inkSoft
        }
    }
    // The outline for where the keyboard or pointer is.
    Rectangle {
        visible: tile.selected || mouse.containsMouse
        anchors.fill: frame
        radius: frame.radius
        color: "transparent"
        border.width: 2
        border.color: Theme.ink
    }
    // The one you're using.
    Rectangle {
        visible: tile.current
        anchors { right: frame.right; bottom: frame.bottom; margins: Theme.s1 }
        width: Theme.icon + 6
        height: width
        radius: Theme.radiusField
        color: Theme.tip
        Icon {
            anchors.centerIn: parent
            name: "check"
            color: Theme.tipInk
        }
    }
    Column {
        anchors { top: frame.bottom; topMargin: Theme.s1; left: frame.left; right: frame.right }
        Label {
            width: parent.width
            text: tile.picture.name ?? ""
        }
        Label {
            visible: text !== ""
            width: parent.width
            text: tile.picture.by ?? ""
            soft: true
            small: true
        }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: tile.clicked()
    }
}
