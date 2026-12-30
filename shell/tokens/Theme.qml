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
        duration: 400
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
    readonly property int textBar: Math.round(pick("bar_text", 12) * scale)
    readonly property int textSmall: Math.round(pick("text_small", 11) * scale)
    readonly property int textHeading: Math.round(pick("text_heading", 18) * scale)

    // ---- Corners. Rounder means further from the edge of the screen.
    readonly property int radiusPanel: pick("radius_panel", 10)
    readonly property int radiusButton: pick("radius_button", 6)
    readonly property int radiusField: pick("radius_field", 4)

    // ---- Space
    readonly property int s1: pick("space_1", 4)
    readonly property int s2: pick("space_2", 8)
    readonly property int s3: pick("space_3", 12)
    readonly property int s4: pick("space_4", 18)

    // ---- Sizes
    readonly property bool bigTargets: Config.v["look.big_targets"] ?? false
    readonly property int control: Math.round(pick("control", bigTargets ? 42 : 30) * Math.max(1, scale * 0.9))
    readonly property int barHeight: Math.max(Config.v["bar.height"] ?? 34, Math.round(textBar * 2))
    readonly property int icon: Math.round(16 * Math.max(1, scale * 0.9))

    // ---- Movement
    readonly property string motion: Config.v["look.motion"] ?? "normal"
    readonly property int open: motion === "off" ? 0 : pick("open_ms", motion === "reduced" ? 80 : 160)
    readonly property int close: motion === "off" ? 0 : pick("close_ms", motion === "reduced" ? 60 : 110)
    readonly property int quick: motion === "off" ? 0 : 90
}
