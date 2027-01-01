// How many updates are waiting. It's only there when there are some.
import QtQuick
import qs.tokens
import qs.parts

BarButton {
    hue: 2
    readonly property int count: Daemon.updates?.count ?? 0
    visible: count > 0 || Shell.editingBar || open
    panel: "updates"
    tip: qsTr("%n update(s) waiting", "", count)
    Row {
        height: parent.height
        spacing: 4
        Icon { name: "download"; color: tint; anchors.verticalCenter: parent.verticalCenter }
        Label { text: count; mono: true; font.pixelSize: Theme.textBar; anchors.verticalCenter: parent.verticalCenter }
    }
}
