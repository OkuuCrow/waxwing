// The logo, but alive. It's four pictures on top of each other: the candle,
// the flame, the bird, and what it wears. The flame can move a little, and
// the bird blinks. Set "head" for the small one that's only a head.

import QtQuick
import Quickshell
import qs.tokens

Item {
    id: bird
    property int size: 96
    property bool head: false
    property bool asleep: false
    property bool moves: Theme.playful && (Config.v["look.bird"] ?? true)
    property string wears: Outfit.name
    property bool blinking: false
    readonly property bool hat: wears === "party" || wears === "santa"
    width: size
    height: size

    function part(name) {
        return "file://" + Quickshell.shellPath("../assets/logo/parts/" + name + ".svg");
    }
    component Layer: Image {
        anchors.fill: parent
        sourceSize: Qt.size(Math.round(bird.size * Screen.devicePixelRatio), Math.round(bird.size * Screen.devicePixelRatio))
        smooth: true
    }

    Layer { visible: !bird.head; source: visible ? bird.part("back") : "" }
    Layer {
        id: flame
        visible: !bird.hat
        source: bird.part(bird.head ? "head-crest" : Config.v["look.loose"] ? "crest-loose" : "crest")
        // The bottom of the flame stays where it is.
        transform: [
            Scale { id: grow; origin.x: flame.width * (bird.head ? 0.44 : 0.58); origin.y: flame.height * (bird.head ? 0.40 : 0.25) },
            Rotation { id: lean; origin.x: flame.width * (bird.head ? 0.44 : 0.58); origin.y: flame.height * (bird.head ? 0.40 : 0.25) }
        ]
    }
    // Eight small steps a second look like a flame, and cost much less than
    // moving smoothly.
    Timer {
        property real time: 0
        interval: 125
        repeat: true
        running: bird.moves && Theme.flicker && bird.visible && !bird.head && !bird.hat && !bird.asleep
        onTriggered: {
            time += 0.125;
            grow.yScale = 1 + 0.035 * Math.sin(time * 7.3) + 0.02 * Math.sin(time * 12.7);
            grow.xScale = 1 - 0.02 * Math.sin(time * 7.3 + 1);
            lean.angle = 1.8 * Math.sin(time * 3.1);
        }
        onRunningChanged: if (!running) { grow.yScale = 1; grow.xScale = 1; lean.angle = 0; }
    }
    // Both are loaded, so a blink doesn't have to wait for a picture.
    readonly property bool shut: asleep || blinking
    Layer { visible: !bird.shut; source: bird.part(bird.head ? "head" : "front") }
    Layer { visible: bird.shut; source: bird.part(bird.head ? "head-asleep" : "front-asleep") }
    Layer {
        visible: bird.wears !== ""
        source: visible ? bird.part((bird.head ? "head-" : "") + "wear-" + bird.wears) : ""
    }
    Timer {
        interval: 4000
        running: bird.moves && bird.visible && !bird.asleep && !bird.head
        repeat: true
        onTriggered: {
            interval = 2500 + Math.random() * 6000;
            bird.blinking = true;
            open.restart();
        }
    }
    Timer { id: open; interval: 130; onTriggered: bird.blinking = false }
}
