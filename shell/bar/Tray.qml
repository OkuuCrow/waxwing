// Icons from apps that run in the background.

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.tokens
import qs.parts

Row {
    id: root
    property string output: ""
    height: parent?.height ?? Theme.barHeight
    readonly property var tucked: Config.v["bar.tray_hidden"] ?? []
    function isTucked(item) {
        const name = ((item.id ?? "") + (item.title ?? "")).toLowerCase();
        return tucked.some(word => word && name.includes(word.toLowerCase()));
    }
    readonly property var items: SystemTray.items.values
    property bool showAll: false

    Repeater {
        model: ScriptModel { values: root.items.filter(item => root.showAll || !root.isTucked(item)) }
        BarButton {
            id: button
            required property var modelData
            output: root.output
            pad: 5
            tip: modelData.tooltipTitle || modelData.title || modelData.id
            onClicked: modelData.onlyMenu ? open() : modelData.activate()
            onMiddleClicked: modelData.secondaryActivate()
            onRightClicked: open()
            onScrolled: steps => modelData.scroll(steps * 120, false)
            function open() {
                if (!modelData.hasMenu)
                    return;
                Shell.anchors[root.output + "/tray"] = button;
                Shell.toggle("tray", root.output, modelData.menu);
            }
            IconImage {
                implicitSize: 16
                source: button.modelData.icon
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
    BarButton {
        visible: root.items.some(item => root.isTucked(item))
        output: root.output
        pad: 4
        tip: root.showAll ? qsTr("Show fewer") : qsTr("Show hidden icons")
        onClicked: root.showAll = !root.showAll
        Icon { name: root.showAll ? "chevron-right" : "chevron-left"; size: 12; color: Theme.inkSoft; anchors.verticalCenter: parent.verticalCenter }
    }
}
