// Opens the clipboard history.
import QtQuick
import qs.tokens
import qs.parts

BarButton {
    hue: 2
    tip: qsTr("Clipboard")
    onClicked: Shell.launcher = "clipboard"
    Icon { name: "clipboard"; color: Daemon.clipboardPrivate ? Theme.tail : tint; anchors.verticalCenter: parent.verticalCenter }
}
