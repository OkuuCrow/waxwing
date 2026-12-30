// The picture next to a notification: what the app sent (like a face), the
// app's icon, or one of our own symbols.

import QtQuick
import Quickshell.Widgets
import qs.tokens
import qs.parts

Item {
    id: root
    property var entry: ({})
    property int size: 32
    readonly property bool hasPicture: (entry.image ?? "") !== "" && picture.status !== Image.Error
    readonly property bool hasIcon: !hasPicture && (entry.icon ?? "") !== ""

    implicitWidth: size
    implicitHeight: size

    ClippingRectangle {
        anchors.fill: parent
        visible: root.hasPicture
        radius: Theme.radiusField
        color: "transparent"
        Image {
            id: picture
            anchors.fill: parent
            source: root.entry.image ?? ""
            sourceSize: Qt.size(root.size * 2, root.size * 2)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
    }
    Image {
        anchors.fill: parent
        visible: root.hasIcon
        source: root.hasIcon ? root.entry.icon : ""
        sourceSize: Qt.size(root.size * 2, root.size * 2)
        fillMode: Image.PreserveAspectFit
        asynchronous: true
    }
    Icon {
        anchors.centerIn: parent
        visible: !root.hasPicture && !root.hasIcon
        name: root.entry.symbol || "bell"
        size: Math.round(root.size * 0.6)
        color: Theme.inkSoft
    }
}
