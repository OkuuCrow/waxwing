// The wax that runs down from the bar. Every drop has its own length and
// width, but they stay the same each time, because the "random" numbers start
// from the monitor's name.

import QtQuick
import qs.tokens
import qs.parts

Canvas {
    id: drips
    property string seedText: ""
    property color color: Theme.plate
    property bool coloured: false
    property real small: 1             // for the previews in Settings
    property bool upwards: false       // the bar is at the bottom of the screen
    property real grown: 0             // 0 to 1, for running down at the start

    readonly property int count: Math.max(4, Math.round(width / (72 * small)))
    onColorChanged: requestPaint()
    onGrownChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onUpwardsChanged: requestPaint()
    Component.onCompleted: flow.start()
    NumberAnimation {
        id: flow
        target: drips
        property: "grown"
        from: Theme.still ? 1 : 0
        to: 1
        duration: Theme.ms(1500)
        easing.type: Easing.OutBack
        easing.overshoot: 1.1
    }

    function dice(number) {
        let mix = 7;
        for (let i = 0; i < seedText.length; i++)
            mix = (mix * 31 + seedText.charCodeAt(i)) % 9973;
        const value = Math.sin(number * 91.7 + mix) * 43758.5453;
        return value - Math.floor(value);
    }

    onPaint: {
        const paint = getContext("2d");
        paint.reset();
        if (upwards) {
            paint.translate(0, height);
            paint.scale(1, -1);
        }
        paint.fillStyle = color;
        // Coloured wax also covers the whole edge, as if the bar was dipped.
        const rim = coloured ? 3 * small : 0;
        paint.beginPath();
        paint.moveTo(0, 0);
        // The corners of the screen get a bit of wax too.
        const corner = Math.min(height, 16 * small) * Math.min(1, grown);
        paint.lineTo(0, corner + rim);
        paint.quadraticCurveTo(0, rim, corner, rim);
        const shines = [];
        for (let i = 0; i < count; i++) {
            // Leave some places empty, so it doesn't look like a fence.
            if (dice(i) < 0.36)
                continue;
            const x = (i + 0.2 + dice(i + 40) * 0.6) * width / count;
            const half = (4.5 + dice(i + 80) * 6) * small;
            const long = Math.max(2, (0.35 + dice(i + 120) * 0.65) * (upwards ? 0.45 : 1) * (height - 1) * grown);
            const round = Math.min(half, long * 0.7);
            const shoulder = half + 6 * small + long * 0.35;
            if (x - shoulder < corner || x + shoulder > width - corner)
                continue;
            paint.lineTo(x - shoulder, rim);
            paint.bezierCurveTo(x - half - 2 * small, rim, x - half, long * 0.25, x - half, long - round);
            paint.bezierCurveTo(x - half, long + round * 0.33, x + half, long + round * 0.33, x + half, long - round);
            paint.bezierCurveTo(x + half, long * 0.25, x + half + 2 * small, rim, x + shoulder, rim);
            if (long > 7 * small)
                shines.push([x - half * 0.38, long - round, half]);
        }
        paint.lineTo(width - corner, rim);
        paint.quadraticCurveTo(width, rim, width, corner + rim);
        paint.lineTo(width, 0);
        paint.closePath();
        paint.fill();
        // A small shine, so it looks wet.
        paint.fillStyle = Qt.rgba(1, 1, 1, coloured ? 0.42 : Theme.dark ? 0.16 : 0.5);
        for (const [x, y, half] of shines) {
            paint.beginPath();
            paint.ellipse(x - half * 0.2, y - half * 0.75, half * 0.4, half * 1.1);
            paint.fill();
        }
    }
}
