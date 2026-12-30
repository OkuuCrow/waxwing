// The outline that shows which control the keyboard is on.

import QtQuick
import qs.tokens

Rectangle {
    property Item around: parent
    anchors.fill: parent
    anchors.margins: -2
    color: "transparent"
    border.width: 2
    border.color: Theme.ink
    radius: (around.radius ?? Theme.radiusButton) + 2
    // Only when you got here with the keyboard, not by clicking.
    visible: around.activeFocus && (around.focusReason === Qt.TabFocusReason || around.focusReason === Qt.BacktabFocusReason || around.focusReason === Qt.ShortcutFocusReason)
}
