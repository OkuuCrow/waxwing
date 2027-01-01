// How long you used each app.
import QtQuick
import qs.tokens
import qs.parts

BarButton {
    hue: 3
    panel: "screentime"
    tip: qsTr("Screen time")
    Icon { name: "chart"; color: tint; anchors.verticalCenter: parent.verticalCenter }
}
