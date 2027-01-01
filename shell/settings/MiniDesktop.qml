// A tiny drawing of the whole desktop. "look" says what's different from how
// it's set up now, so you can see a look before you use it.

import QtQuick
import Quickshell
import qs.tokens
import qs.parts
import qs.bar

Item {
    id: desk
    property var look: ({})
    property bool original: false      // compare with how Waxwing comes
    property bool busy: false          // lets the weather move
    property string picture: Daemon.wallpaper.path ?? ""
    readonly property real k: width / 430       // how small everything is

    function v(key) {
        if (look[key] !== undefined)
            return look[key];
        return original ? Pages.info(key)?.default : Config.v[key];
    }
    readonly property string bar: v("bar.style") ?? "plain"
    readonly property bool quiet: v("look.lively") === "quiet"
    readonly property int gap: bar === "islands" || bar === "floating" ? (v("bar.margin") ?? 6) * k * 1.4 : 0
    readonly property int tall: Math.round((v("bar.height") ?? 34) * k * 0.95)
    readonly property int between: Math.round((v("windows.gaps") ?? 10) * k)
    readonly property int rounding: Math.round((v("windows.radius") ?? 12) * k)
    readonly property bool atBottom: v("bar.edge") === "bottom"

    Picture { anchors.fill: parent; path: desk.picture }
    Rectangle { anchors.fill: parent; color: "black"; opacity: desk.v("wallpaper.dim") ?? 0 }

    // ---- Weather, a few times bigger than the real one so you can see it
    Loader {
        anchors.fill: parent
        readonly property var kinds: ["none", "snow", "rain", "leaves", "petals", "fireflies", "stars", "fireworks", "lanterns", "bubbles"]
        readonly property int kind: kinds.indexOf(desk.v("wallpaper.weather") ?? "none")
        active: kind > 0
        sourceComponent: ShaderEffect {
            property real time: 40
            readonly property real kind: parent.kind
            readonly property real amount: 0.9
            readonly property color waxColour: Theme.tip
            readonly property color glowColour: Theme.tail
            readonly property size size: Qt.size(width * 2.6, height * 2.6)
            fragmentShader: "file://" + Quickshell.shellPath("../assets/shaders/weather.qsb")
            Timer { interval: 40; repeat: true; running: desk.busy; onTriggered: parent.time += 0.04 }
        }
    }

    // ---- Two windows
    Row {
        x: desk.between
        y: (desk.atBottom ? 0 : desk.tall + desk.gap) + desk.between
        spacing: desk.between
        Repeater {
            model: 2
            MiniWindow {
                required property int index
                width: Math.round((desk.width - desk.between * 3) * (index === 0 ? 0.56 : 0.3))
                height: Math.round((desk.height - desk.tall - desk.gap - desk.between * 2) * (desk.height > desk.width / 2 ? 0.8 : 1))
                radius: desk.rounding
                line: Math.max(1, (desk.v("windows.border") ?? 2) * desk.k * 1.6)
                border.color: index === 0 ? Theme.tip : Theme.line
            }
        }
    }

    // ---- The bar
    Item {
        id: strip
        x: desk.gap
        y: desk.atBottom ? parent.height - height - desk.gap : desk.gap
        width: parent.width - desk.gap * 2
        height: desk.tall
        Loader {
            active: desk.v("bar.drips") === true && desk.bar === "plain"
            width: parent.width
            height: (desk.v("bar.drip") ?? 18) * desk.k * 1.1 + 1
            y: desk.atBottom ? -height : parent.height
            sourceComponent: Drips { seedText: "preview"; small: desk.k * 1.35; coloured: desk.v("bar.wax") !== "bar"; color: coloured ? Theme.tip : Theme.plate; upwards: desk.atBottom }
        }
        Rectangle {
            visible: desk.bar !== "islands"
            anchors.fill: parent
            radius: desk.bar === "floating" ? Math.min(height / 2, (desk.v("look.corners") ?? 16) * desk.k) : 0
            color: Theme.plate
        }
        component Island: Rectangle {
            visible: desk.bar === "islands"
            height: strip.height
            radius: Math.min(height / 2, (desk.v("look.corners") ?? 16) * desk.k)
            color: Theme.plate
        }
        Island { width: marks.width + desk.k * 26 }
        Island { width: desk.k * 60; anchors.horizontalCenter: parent.horizontalCenter }
        Island { width: desk.k * 110; anchors.right: parent.right }

        Row {
            id: marks
            x: 12 * desk.k
            height: parent.height
            spacing: 5 * desk.k
            Bird { size: Math.round(18 * desk.k); crest: desk.quiet ? Theme.ink : Theme.tip; anchors.verticalCenter: parent.verticalCenter }
            Item { width: 3 * desk.k; height: 1 }
            Repeater {
                model: 3
                Item {
                    id: mark
                    required property int index
                    readonly property bool here: index === 1
                    readonly property string style: desk.v("workspaces.style") ?? "candles"
                    width: (style === "dots" && here ? 14 : 8) * desk.k
                    height: parent.height
                    Rectangle {
                        visible: mark.style !== "numbers" && mark.style !== "names"
                        readonly property bool candle: mark.style === "candles"
                        width: parent.width
                        height: candle ? [9, 12, 5][mark.index] * desk.k : 8 * desk.k
                        radius: candle ? 2 * desk.k : height / 2
                        y: candle ? parent.height - height - 5 * desk.k : (parent.height - height) / 2
                        color: candle ? (mark.here ? Theme.ink : Theme.inkSoft) : mark.here ? Theme.tip : mark.style === "berries" ? Theme.hue(2) : Theme.inkSoft
                        FlameShape { visible: mark.here && parent.candle && desk.v("look.flames") !== "none"; width: 7 * desk.k; height: 8 * desk.k; anchors { bottom: parent.top; horizontalCenter: parent.horizontalCenter } }
                    }
                    Label { visible: mark.style === "numbers" || mark.style === "names"; anchors.centerIn: parent; text: mark.index + 1; bold: mark.here; soft: !mark.here; font.pixelSize: Math.max(6, Math.round(12 * desk.k)) }
                }
            }
        }
        Row {
            anchors { right: parent.right; rightMargin: 12 * desk.k; verticalCenter: parent.verticalCenter }
            spacing: 6 * desk.k
            Repeater {
                model: 3
                Rectangle {
                    required property int index
                    width: 7 * desk.k
                    height: width
                    radius: width / 2
                    anchors.verticalCenter: parent.verticalCenter
                    color: desk.quiet ? Theme.inkSoft : Theme.hue([1, 3, 4][index])
                }
            }
            Rectangle { width: 40 * desk.k; height: 6 * desk.k; radius: height / 2; color: Theme.ink; anchors.verticalCenter: parent.verticalCenter }
        }
    }
}
