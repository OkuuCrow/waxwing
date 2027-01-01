// The 3D bird. Nothing 3D runs here: one whole turn was drawn ahead of time
// as 96 small pictures on one sheet (see tools/bird3d). We only show another
// piece of that sheet a few times a second, which costs next to nothing.

import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.tokens

Item {
    id: bird
    property int size: 28
    property string sheet: "whole"          // "whole", "close" or "big"
    property string when: Config.v["look.spin_when"] ?? "always"
    property bool pointed: false
    property bool allowed: true
    property real seconds: Config.v["look.spin_seconds"] ?? 8
    property int fps: Config.v["look.spin_fps"] ?? 12
    readonly property int count: 96
    readonly property int across: 12
    // How far it's turned, in pictures. You can set it to turn it by hand.
    property real place: 0
    readonly property int picture: ((Math.floor(place) % count) + count) % count
    readonly property bool saving: UPower.onBattery && !(Config.v["look.spin_battery"] ?? false)
    readonly property bool still: !allowed || !visible || Theme.still || Theme.motion === "reduced" || Daemon.gameMode || saving
    // For "once a minute" and "when I point at it": goes on until it looks ahead again.
    property bool turning: false
    readonly property bool running: !still && (when === "always" || turning || pointed)
    width: size
    height: size
    clip: true

    function spin() {
        turning = true;
    }
    onPointedChanged: if (pointed) turning = true

    Image {
        id: strip
        readonly property int cell: Math.round(bird.size * Screen.devicePixelRatio)
        source: "file://" + Quickshell.shellPath("../assets/bird3d/" + bird.sheet + ".png")
        // It's made smaller while loading, so only the small one is in memory.
        sourceSize: Qt.size(cell * bird.across, cell * bird.count / bird.across)
        width: bird.size * bird.across
        height: bird.size * bird.count / bird.across
        x: -(bird.picture % bird.across) * bird.size
        y: -Math.floor(bird.picture / bird.across) * bird.size
        asynchronous: true
        smooth: true
    }
    Timer {
        interval: Math.round(1000 / Math.max(1, bird.fps))
        repeat: true
        running: bird.running
        onTriggered: {
            const next = bird.place + bird.count / Math.max(1, bird.seconds) * interval / 1000;
            if (next >= bird.count && !bird.pointed && bird.when !== "always")
                bird.turning = false;
            bird.place = next >= bird.count ? (bird.turning || bird.when === "always" || bird.pointed ? next - bird.count : 0) : next;
        }
    }
    Timer {
        interval: 60000
        repeat: true
        running: bird.when === "sometimes" && !bird.still
        onTriggered: bird.spin()
    }
}
