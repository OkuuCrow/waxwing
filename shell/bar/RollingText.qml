// Text where each letter rolls to its new value, like the number wheels on an
// old alarm clock. Only the letters that changed move.

import QtQuick
import qs.tokens
import qs.parts

Row {
    id: roll
    property string text: ""
    property int size: Theme.textBar
    property color color: Theme.ink
    readonly property bool moves: !Theme.still && Theme.motion !== "reduced"

    // All numbers get the same width, so the bar doesn't wobble.
    TextMetrics { id: digit; font.family: Theme.font; font.pixelSize: roll.size; font.weight: Font.DemiBold; text: "0" }

    Repeater {
        model: roll.text.length
        Item {
            id: letter
            required property int index
            readonly property string now: roll.text[index] ?? ""
            readonly property bool number: now >= "0" && now <= "9"
            property string before: ""
            property real part: 1
            width: number ? Math.ceil(digit.advanceWidth) : front.implicitWidth
            height: roll.height
            clip: true
            onNowChanged: {
                if (before !== "" && roll.moves && number) {
                    back.text = before;
                    part = 0;
                    turn.restart();
                }
                before = now;
            }
            Component.onCompleted: before = now
            NumberAnimation {
                id: turn
                target: letter
                property: "part"
                to: 1
                duration: Theme.ms(420)
                easing.type: Theme.curve
                easing.overshoot: 1.3
            }
            Label {
                id: front
                anchors.horizontalCenter: parent.horizontalCenter
                height: parent.height
                y: (1 - letter.part) * parent.height * 0.8
                text: letter.now
                bold: true
                color: roll.color
                font.pixelSize: roll.size
                elide: Text.ElideNone
            }
            Label {
                id: back
                visible: letter.part < 1
                anchors.horizontalCenter: parent.horizontalCenter
                height: parent.height
                y: -letter.part * parent.height * 0.8
                bold: true
                color: roll.color
                font.pixelSize: roll.size
                elide: Text.ElideNone
            }
        }
    }
}
