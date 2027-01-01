pragma Singleton

// Every colour, size and duration in Waxwing comes from here.
// Nothing else in the shell should have its own numbers for these.
//
// You can change any of them in waxwing.toml:
//     [tokens]
//     radius_panel = 0
//     bar_text = 14

import QtQuick
import Quickshell
import qs.parts

Singleton {
    id: theme

    // ---- Colours, from the wallpaper. When they change, everything fades
    // from the old set to the new one together.
    property var before: normal
    property var after: normal
    property real part: 1       // how far the fade is, 0 to 1
    readonly property var normal: ({
        mode: "dark", ground: "#181a1b", raised: "#2c2e30", line: "#3c3f41", ink: "#e8e9ea", ink_soft: "#adb0b2",
        tip: "#d9626c", on_tip: "#121212", tail: "#e0b04a", good: "#6fb884", warn: "#d9a441", hot: "#e5674f"
    })

    function mix(name) {
        const to = Qt.color(after[name] ?? normal[name]);
        if (part >= 1)
            return to;
        const from = Qt.color(before[name] ?? normal[name]);
        const step = (a, b) => a + (b - a) * part;
        return Qt.rgba(step(from.r, to.r), step(from.g, to.g), step(from.b, to.b), 1);
    }
    readonly property color ground: mix("ground")
    readonly property color raised: mix("raised")
    readonly property color line: mix("line")
    readonly property color ink: mix("ink")
    readonly property color inkSoft: mix("ink_soft")
    // Only for things that are active, and only small.
    readonly property color tip: mix("tip")
    // Text on top of the tip colour.
    readonly property color tipInk: mix("on_tip")
    // For things that need attention.
    readonly property color tail: mix("tail")
    readonly property color good: mix("good")
    readonly property color warn: mix("warn")
    readonly property color hot: mix("hot")
    readonly property bool dark: after.mode !== "light"

    // ---- How much colour. 0 is quiet, 1 is some, 2 is lively.
    readonly property int lively: ({ quiet: 0, some: 1 })[Config.v["look.lively"]] ?? 2
    // What panels and the bar are made of. A lively one has a bit of the
    // accent colour in it.
    readonly property color plate: blend(ground, tip, lively === 2 ? (dark ? 0.07 : 0.06) : lively === 1 ? 0.03 : 0)
    // Something that's switched on.
    readonly property color lit: lively === 0 ? raised : blend(raised, tip, lively === 2 ? (dark ? 0.38 : 0.28) : 0.18)
    readonly property color litInk: lively === 2 ? (dark ? Qt.lighter(ink, 1.05) : ink) : ink

    // Candle wax. White candles would be black in light mode, so they're pink.
    readonly property color wax: dark ? ink : blend(raised, tip, 0.5)

    function blend(a, b, much) {
        return Qt.rgba(a.r + (b.r - a.r) * much, a.g + (b.g - a.g) * much, a.b + (b.b - a.b) * much, 1);
    }
    // One of five colours that go together. 0 is the accent, 1 is the tail,
    // and the others are turned around the colour wheel from there.
    function hue(number) {
        if (lively === 0)
            return inkSoft;
        const from = number % 5 === 1 ? tail : tip;
        if (number % 5 < 2)
            return lively === 1 ? blend(inkSoft, from, 0.6) : from;
        const turned = ((from.hslHue < 0 ? 0 : from.hslHue) + [0, 0, 0.42, 0.58, 0.8][number % 5]) % 1;
        const colour = Qt.hsla(turned, Math.min(0.62, Math.max(0.3, from.hslSaturation)), dark ? 0.72 : 0.4, 1);
        return lively === 1 ? blend(inkSoft, colour, 0.6) : colour;
    }

    function use(palette) {
        if (!palette.ground)
            return;
        before = after;
        after = palette;
        // The very first colours should be there right away.
        if (before === normal || motion === "off") {
            part = 1;
        } else {
            part = 0;
            fade.restart();
        }
    }
    Connections {
        target: Daemon
        function onPaletteChanged() {
            theme.use(Daemon.palette);
        }
    }
    Component.onCompleted: use(Daemon.palette)
    NumberAnimation {
        id: fade
        target: theme
        property: "part"
        to: 1
        duration: theme.ms(500)
        easing.type: Easing.InOutQuad
    }

    // Lets the [tokens] section replace a number.
    readonly property var changes: Config.v["tokens"] ?? {}
    function pick(name, normal) {
        return changes[name] ?? normal;
    }

    // ---- Text
    readonly property real scale: Config.v["look.text_scale"] ?? 1
    readonly property string font: Config.v["look.font"] || "Atkinson Hyperlegible Next"
    readonly property string mono: Config.v["look.mono_font"] || "Atkinson Hyperlegible Mono"
    readonly property int textBody: Math.round(pick("text_body", 13) * scale)
    readonly property int textBar: Math.round(pick("bar_text", Config.v["bar.text"] ?? 12) * scale)
    readonly property int textSmall: Math.round(pick("text_small", 11) * scale)
    readonly property int textHeading: Math.round(pick("text_heading", 18) * scale)

    // ---- Corners. Rounder means further from the edge of the screen.
    readonly property int corners: Config.v["look.corners"] ?? 16
    readonly property int radiusPanel: pick("radius_panel", corners)
    readonly property int radiusButton: pick("radius_button", Math.round(corners * 0.62))
    readonly property int radiusField: pick("radius_field", Math.round(corners * 0.45))

    // ---- Space
    readonly property int s1: pick("space_1", 4)
    readonly property int s2: pick("space_2", 8)
    readonly property int s3: pick("space_3", 12)
    readonly property int s4: pick("space_4", 18)

    // ---- Sizes
    readonly property bool bigTargets: Config.v["look.big_targets"] ?? false
    readonly property int control: Math.round(pick("control", bigTargets ? 42 : 30) * Math.max(1, scale * 0.9))
    readonly property int barHeight: Math.max(Config.v["bar.height"] ?? 34, Math.round(textBar * 2))
    // The bar's shape. "plain", "islands" or "floating".
    readonly property string barStyle: Config.v["bar.style"] ?? "plain"
    readonly property int barGap: barStyle === "islands" || barStyle === "floating" ? Config.v["bar.margin"] ?? 6 : 0
    readonly property int icon: Math.round(16 * Math.max(1, scale * 0.9))

    // ---- Movement
    readonly property string motion: Config.v["look.motion"] ?? "playful"
    readonly property real speed: Math.max(0.1, Config.v["look.speed"] ?? 1)
    readonly property bool still: motion === "off"
    // Playful things go a bit too far and come back. "over" is how far.
    readonly property bool playful: motion === "playful"
    readonly property int curve: playful ? Easing.OutBack : Easing.OutCubic
    readonly property real over: 1.5
    // Flames can move, stand still, or not be there at all.
    readonly property bool flames: (Config.v["look.flames"] ?? "still") !== "none"
    readonly property bool flicker: Config.v["look.flames"] === "moving" && !still
    // A time in milliseconds, made to fit the speed you chose.
    function ms(time) {
        return still ? 0 : Math.round(time * (motion === "reduced" ? 0.5 : 1) / speed);
    }
    readonly property int open: ms(pick("open_ms", playful ? 280 : 160))
    readonly property int close: ms(pick("close_ms", playful ? 140 : 110))
    readonly property int quick: ms(playful ? 170 : 90)
}
