// The settings of one monitor.

import QtQuick
import qs.tokens
import qs.parts

Column {
    id: settings
    property var monitor: null
    property var output: null          // what niri says about it
    property bool canTurnOff: true
    signal changed(var changes)

    readonly property bool on: monitor !== null && !monitor.off
    readonly property var modes: output?.modes ?? []
    readonly property string size: (monitor?.mode ?? "").split("@")[0]
    readonly property bool mirrored: (monitor?.transform ?? "").startsWith("flipped")
    readonly property string turn: (monitor?.transform ?? "normal").replace(/^flipped-?/, "") || "normal"

    // Every size once, biggest first.
    readonly property var sizes: {
        const sorted = Array.from(modes).sort((a, b) => b.width * b.height - a.width * a.height || b.width - a.width);
        const names = sorted.map(mode => mode.width + "x" + mode.height);
        return names.filter((name, i) => names.indexOf(name) === i).map(name => ({ value: name, label: name.replace("x", " x ") }));
    }
    function ratesFor(size) {
        const rates = modes.filter(mode => mode.width + "x" + mode.height === size).map(mode => mode.refresh_rate);
        return rates.filter((rate, i) => rates.indexOf(rate) === i).sort((a, b) => b - a);
    }
    function setMode(size, rate) {
        changed({ mode: size + "@" + (rate / 1000).toFixed(3) });
    }
    function setTurn(turn, mirrored) {
        if (mirrored)
            changed({ transform: turn === "normal" ? "flipped" : "flipped-" + turn });
        else
            changed({ transform: turn });
    }

    Section {
        width: parent.width
        title: Screens.title(settings.monitor?.name ?? "")
    }
    Line {
        visible: settings.canTurnOff || !settings.on
        width: parent.width
        title: qsTr("Use this monitor")
        Toggle {
            label: qsTr("Use this monitor")
            on: settings.on
            onToggled: on => settings.changed({ off: !on })
        }
    }
    Column {
        visible: settings.on
        width: parent.width
        Line {
            id: sizeLine
            width: parent.width
            title: qsTr("Resolution")
            Control {
                room: sizeLine.width
                info: ({ type: "choice", label: qsTr("Resolution"), options: settings.sizes })
                value: settings.size
                // Keep the fastest rate for the new size.
                onPicked: size => settings.setMode(size, settings.ratesFor(size)[0])
            }
        }
        Line {
            id: rateLine
            width: parent.width
            title: qsTr("Refresh rate")
            Control {
                room: rateLine.width
                info: ({
                    type: "choice",
                    label: qsTr("Refresh rate"),
                    options: settings.ratesFor(settings.size).map(rate => ({ value: (rate / 1000).toFixed(3), label: qsTr("%1 Hz").arg(parseFloat((rate / 1000).toFixed(2))) }))
                })
                value: (settings.monitor?.mode ?? "").split("@")[1] ?? ""
                onPicked: rate => settings.setMode(settings.size, Math.round(rate * 1000))
            }
        }
        Line {
            width: parent.width
            title: qsTr("Scale")
            help: qsTr("Bigger numbers make everything on it bigger.")
            Control {
                info: ({ type: "float", label: qsTr("Scale"), min: 0.5, max: 4, step: 0.25 })
                value: settings.monitor?.scale ?? 1
                onPicked: scale => settings.changed({ scale: scale })
            }
        }
        Line {
            id: turnLine
            width: parent.width
            title: qsTr("Turned")
            Control {
                room: turnLine.width
                info: ({
                    type: "choice",
                    label: qsTr("Turned"),
                    options: [
                        { value: "normal", label: qsTr("Not at all") }, { value: "90", label: qsTr("Left") },
                        { value: "270", label: qsTr("Right") }, { value: "180", label: qsTr("Upside down") }
                    ]
                })
                value: settings.turn
                onPicked: turn => settings.setTurn(turn, settings.mirrored)
            }
        }
        Line {
            width: parent.width
            title: qsTr("Mirror image")
            help: qsTr("For projectors that shine through a screen from behind.")
            Toggle {
                label: qsTr("Mirror image")
                on: settings.mirrored
                onToggled: on => settings.setTurn(settings.turn, on)
            }
        }
        Line {
            visible: settings.output?.vrr_supported ?? false
            width: parent.width
            title: qsTr("Variable refresh rate")
            help: qsTr("Smoother games. Only used while a window asks for it.")
            Toggle {
                label: qsTr("Variable refresh rate")
                on: settings.monitor?.vrr ?? false
                onToggled: on => settings.changed({ vrr: on })
            }
        }
    }
}
