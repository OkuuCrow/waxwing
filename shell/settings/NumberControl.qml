// A slider with the number next to it. You can type the number too.

import QtQuick
import qs.tokens
import qs.parts

Row {
    id: control
    property var info: ({})
    property real value: 0
    signal picked(real value)

    readonly property real low: info.min ?? 0
    readonly property real high: info.max ?? 100
    readonly property real step: info.step ?? 1
    // With thousands of steps a slider is too jumpy to be useful.
    readonly property bool useSlider: (high - low) / step <= 600
    spacing: Theme.s3

    // 0.6000001 -> "0.6"
    function show(number) {
        const digits = info.type === "int" ? 0 : 3;
        return String(parseFloat(number.toFixed(digits)));
    }
    function choose(number) {
        if (isNaN(number)) {
            box.text = show(value);
            return;
        }
        number = Math.max(low, Math.min(high, number));
        if (info.type === "int")
            number = Math.round(number);
        box.text = show(number);
        if (number !== value)
            picked(number);
    }
    onValueChanged: if (!slider.dragging) box.text = show(value)

    Slider {
        id: slider
        property bool dragging: false
        visible: control.useSlider
        anchors.verticalCenter: parent.verticalCenter
        value: control.value
        from: control.low
        to: control.high
        step: control.step
        wheel: false
        label: control.info.label ?? ""
        onMoved: value => {
            dragging = true;
            box.text = control.show(value);
        }
        onReleased: value => {
            dragging = false;
            control.choose(value);
        }
    }
    Field {
        id: box
        width: Math.round(64 * Theme.scale)
        mono: true
        label: control.info.label ?? ""
        text: control.show(control.value)
        Connections {
            target: box.input
            function onEditingFinished() { control.choose(parseFloat(box.text.replace(",", "."))); }
        }
        Keys.onUpPressed: control.choose(control.value + control.step)
        Keys.onDownPressed: control.choose(control.value - control.step)
    }
}
