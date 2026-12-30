// Opens the clipboard history.
import QtQuick
import qs.tokens
import qs.parts

BarButton {
    tip: qsTr("Clipboard")
    onClicked: Shell.launcher = "clipboard"
    Icon { name: "clipboard"; color: Daemon.clipboardPrivate ? Theme.tail : Theme.ink; anchors.verticalCenter: parent.verticalCenter }
}
