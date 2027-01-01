// Snow, rain, leaves and so on. It draws 30 times a second, and stops when
// nobody can see it or when the laptop is on battery.

import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.tokens
import qs.parts

Loader {
    id: weather
    property string chosen: Config.v["wallpaper.weather"] ?? "none"
    property bool wanted: true
    readonly property var kinds: ["none", "snow", "rain", "leaves", "petals", "fireflies", "stars", "fireworks", "lanterns", "bubbles"]
    readonly property string kind: chosen === "season" ? season() : chosen === "outside" ? Sky.outside : chosen
    readonly property bool saving: UPower.onBattery && !(Config.v["wallpaper.weather_battery"] ?? false)
    readonly property bool moving: wanted && visible && !saving && !Daemon.gameMode && Theme.motion !== "off" && Theme.motion !== "reduced"
    active: kinds.indexOf(kind) > 0 && Theme.motion !== "off" && !Daemon.gameMode

    // Seasons are the other way around south of the equator.
    function season() {
        const south = (Config.v["colour.latitude"] ?? 0) < 0;
        const today = Shell.now;
        // Happy new year!
        if ((today.getMonth() === 11 && today.getDate() === 31) || (today.getMonth() === 0 && today.getDate() === 1))
            return "fireworks";
        const month = (new Date().getMonth() + (south ? 6 : 0)) % 12;
        return month < 2 || month === 11 ? "snow" : month < 5 ? "petals" : month < 8 ? "fireflies" : "leaves";
    }

    sourceComponent: ShaderEffect {
        property real time: 40
        readonly property real kind: weather.kinds.indexOf(weather.kind)
        readonly property real amount: Config.v["wallpaper.weather_amount"] ?? 0.5
        readonly property color waxColour: Theme.tip
        readonly property color glowColour: Theme.tail
        readonly property size size: Qt.size(width, height)
        fragmentShader: "file://" + Quickshell.shellPath("../assets/shaders/weather.qsb")
        opacity: 0
        Component.onCompleted: opacity = 1
        Behavior on opacity { NumberAnimation { duration: 900 } }
        Timer {
            interval: 33
            repeat: true
            running: weather.moving
            onTriggered: parent.time += 0.033 * Theme.speed
        }
    }
}
