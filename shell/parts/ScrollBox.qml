// Something that scrolls, with a thin bar on the right when it's needed.

import QtQuick
import qs.tokens

Flickable {
    id: box
    default property alias content: holder.data
    contentWidth: width
    contentHeight: holder.childrenRect.height
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    implicitHeight: contentHeight

    // Scrolls just enough to show an item, for keyboard use.
    function reveal(item) {
        const y = item.mapToItem(holder, 0, 0).y;
        if (y < contentY)
            contentY = y;
        else if (y + item.height > contentY + height)
            contentY = y + item.height - height;
    }

    Item {
        id: holder
        width: box.width
        height: childrenRect.height
    }
    Rectangle {
        parent: box
        visible: box.contentHeight > box.height + 1
        anchors.right: parent.right
        width: 3
        radius: 1
        color: Theme.line
        height: Math.max(24, box.height * box.height / Math.max(1, box.contentHeight))
        y: box.contentY / Math.max(1, box.contentHeight - box.height) * (box.height - height)
    }
}
