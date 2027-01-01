// The bird on the bar. It blinks, tilts its head when you point at it, hops
// when something happens, nods to music, and sleeps during Do Not Disturb.
// It only moves for a moment each time, so it hardly uses any power.

import QtQuick
import Quickshell.Services.Mpris
import qs.tokens
import qs.parts

Item {
    id: bird
    property int size: 22
    property bool looking: false        // somebody is pointing at it
    readonly property bool alive: (Config.v["look.bird"] ?? true) && Theme.playful
    readonly property bool asleep: Shell.dnd
    readonly property bool colour: (Config.v["look.bar_bird"] ?? "colour") === "colour"
    readonly property bool spins: Config.v["look.spin"] ?? false
    readonly property bool music: alive && !asleep && Mpris.players.values.some(p => p.isPlaying)
    property bool blinking: false
    width: size
    height: size

    function hop() {
        if (spins)
            turning.item?.spin();
        if (alive && !asleep)
            jump.restart();
    }
    // Scrolling on the bird turns the 3D one by hand.
    signal turned(int steps)
    function peck() {
        if (alive)
            nod.restart();
    }
    Connections {
        target: Shell
        function onHopped() { bird.hop(); }
    }

    // A 3D bird that turns, a small one in colour, or one in one colour.
    Item {
        id: picture
        width: bird.size
        height: bird.size
        transformOrigin: Item.Bottom
        rotation: bird.looking && bird.alive && !bird.spins ? -9 : 0
        Behavior on rotation { enabled: !nod.running && !sway.running; NumberAnimation { duration: Theme.quick; easing.type: Theme.curve } }
        transform: [
            Scale { id: squash; origin.x: bird.size / 2; origin.y: bird.size },
            Translate { id: lift }
        ]
        // A bar that hides would leave the tiny window behind, so then the
        // bird is part of the bar.
        readonly property bool hides: Config.v["bar.auto_hide"] ?? false
        Loader {
            anchors.centerIn: parent
            active: bird.spins && picture.hides
            sourceComponent: SpinningBird {
                size: bird.size + 9
                sheet: Config.v["look.spin_view"] ?? "whole"
                pointed: bird.looking
                allowed: !Shell.fullscreen && !bird.asleep && !Daemon.locked
            }
        }
        Loader {
            id: turning
            active: bird.spins && !picture.hides
            sourceComponent: BirdWindow {
                over: bird
                // The whole bird is thin, so it can be a bit bigger.
                size: bird.size + 9
                pointed: bird.looking
                allowed: !Shell.fullscreen && !bird.asleep && !Daemon.locked
                Connections {
                    target: bird
                    function onTurned(steps) { place += steps * 4; }
                }
            }
        }
        Loader {
            active: !bird.spins && bird.colour
            sourceComponent: Waxwing {
                head: true
                size: bird.size
                asleep: bird.asleep || bird.blinking
            }
        }
        Loader {
            active: !bird.spins && !bird.colour
            sourceComponent: Bird {
                size: bird.size
                asleep: bird.asleep || bird.blinking
                crest: Theme.lively > 0 ? Theme.tip : color
            }
        }
    }

    // ---- Blinks every few seconds
    Timer {
        interval: 5000
        running: bird.alive && !bird.asleep
        repeat: true
        onTriggered: {
            interval = 3000 + Math.random() * 7000;
            bird.blinking = true;
        }
    }
    // Two timers and no animation, so nothing has to be drawn in between.
    Timer {
        interval: 130
        running: bird.blinking
        onTriggered: bird.blinking = false
    }

    // ---- A hop: crouch, jump, land, stand up
    SequentialAnimation {
        id: jump
        ParallelAnimation {
            NumberAnimation { target: squash; property: "yScale"; to: 0.8; duration: Theme.ms(90) }
            NumberAnimation { target: squash; property: "xScale"; to: 1.15; duration: Theme.ms(90) }
        }
        ParallelAnimation {
            NumberAnimation { target: lift; property: "y"; to: -6; duration: Theme.ms(140); easing.type: Easing.OutQuad }
            NumberAnimation { target: squash; property: "yScale"; to: 1.12; duration: Theme.ms(140) }
            NumberAnimation { target: squash; property: "xScale"; to: 0.92; duration: Theme.ms(140) }
        }
        NumberAnimation { target: lift; property: "y"; to: 0; duration: Theme.ms(130); easing.type: Easing.InQuad }
        ParallelAnimation {
            NumberAnimation { target: squash; property: "yScale"; from: 0.82; to: 1; duration: Theme.ms(260); easing.type: Easing.OutBack; easing.overshoot: 3 }
            NumberAnimation { target: squash; property: "xScale"; from: 1.12; to: 1; duration: Theme.ms(260); easing.type: Easing.OutBack; easing.overshoot: 3 }
        }
    }
    // ---- A peck, when you click it
    SequentialAnimation {
        id: nod
        NumberAnimation { target: picture; property: "rotation"; to: 24; duration: Theme.ms(80); easing.type: Easing.InQuad }
        NumberAnimation { target: picture; property: "rotation"; to: 0; duration: Theme.ms(260); easing.type: Easing.OutBack; easing.overshoot: 3 }
    }
    // ---- Nods along to the music
    SequentialAnimation {
        id: sway
        running: false
        NumberAnimation { target: picture; property: "rotation"; to: 9; duration: Theme.ms(160); easing.type: Easing.OutQuad }
        NumberAnimation { target: picture; property: "rotation"; to: 0; duration: Theme.ms(240); easing.type: Easing.OutBack }
    }
    Timer {
        interval: 1150
        repeat: true
        running: bird.music
        onTriggered: sway.restart()
    }
    // ---- A small z while it sleeps
    Label {
        id: snore
        visible: opacity > 0
        opacity: 0
        text: "z"
        bold: true
        font.pixelSize: 9
        x: bird.size - 5
        SequentialAnimation {
            loops: Animation.Infinite
            running: bird.alive && bird.asleep && Shell.fullscreen === false
            // It can stop halfway through a z.
            onRunningChanged: if (!running) snore.opacity = 0
            ParallelAnimation {
                NumberAnimation { target: snore; property: "y"; from: 6; to: -5; duration: 1300 }
                SequentialAnimation {
                    NumberAnimation { target: snore; property: "opacity"; to: 1; duration: 300 }
                    NumberAnimation { target: snore; property: "opacity"; to: 0; duration: 1000 }
                }
            }
            PauseAnimation { duration: 6000 }
        }
    }
}
