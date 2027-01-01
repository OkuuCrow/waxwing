// Screenshots, recording and reading the screen.
import QtQuick
import qs.tokens
import qs.parts

BarButton {
    hue: 3
    panel: "capture"
    tip: qsTr("Capture the screen")
    Icon { name: "screenshot"; color: tint; anchors.verticalCenter: parent.verticalCenter }
}
