// The plate behind a desktop widget, so its text can be read.

import QtQuick
import qs.tokens
import qs.parts

Rectangle {
    default property alias content: holder.data
    property int wide: Math.round(250 * Theme.scale)
    width: wide
    height: holder.childrenRect.height + Theme.s3 * 2
    radius: Theme.radiusPanel
    color: Qt.alpha(Theme.ground, 0.88)
    Item {
        id: holder
        x: Theme.s3
        y: Theme.s3
        width: parent.width - Theme.s3 * 2
    }
}
