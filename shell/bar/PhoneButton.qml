// Your phone, through KDE Connect.
import QtQuick
import qs.tokens
import qs.parts

BarButton {
    hue: 2
    panel: "phone"
    tip: qsTr("Phone")
    Icon { name: "phone"; color: tint; anchors.verticalCenter: parent.verticalCenter }
}
