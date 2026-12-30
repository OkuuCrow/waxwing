// Keeps a window in memory only while it's wanted, plus a moment
// afterwards so it can fade out.

import QtQuick
import Quickshell

Scope {
    id: keeper
    property bool wanted: false
    default property alias component: loader.component

    function update() {
        if (wanted) {
            fading.stop();
            loader.active = true;
        } else {
            fading.restart();
        }
    }
    onWantedChanged: update()
    Component.onCompleted: if (wanted) update()

    LazyLoader { id: loader }
    Timer {
        id: fading
        interval: 400
        onTriggered: loader.active = false
    }
}
