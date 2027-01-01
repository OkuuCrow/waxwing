// Quick notes.
import QtQuick
import qs.tokens
import qs.parts

BarButton {
    hue: 1
    panel: "notes"
    tip: qsTr("Notes")
    Icon { name: "note"; color: tint; anchors.verticalCenter: parent.verticalCenter }
}
