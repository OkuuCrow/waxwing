// Bars, dots, a wave or candles that move with the music.

import QtQuick
import QtQuick.Shapes
import qs.tokens

Item {
    id: dance
    property int count: 14
    property string style: Config.v["music.style"] ?? "bars"
    property bool colourful: Theme.lively > 0
    property bool watching: visible
    readonly property var levels: Music.take(count)
    readonly property real gap: Math.max(1, width / count * 0.32)
    readonly property real wide: width / count - gap
    onWatchingChanged: watch()
    Component.onCompleted: watch()
    Component.onDestruction: if (counted) Music.watchers -= 1
    // cava runs for as long as somebody is counted here.
    property bool counted: false
    function watch() {
        if (watching === counted)
            return;
        counted = watching;
        Music.watchers += watching ? 1 : -1;
    }
    function colourAt(part) {
        return colourful ? Theme.blend(Theme.tip, Theme.tail, part) : Theme.inkSoft;
    }

    Repeater {
        model: dance.style === "wave" ? 0 : dance.count
        Item {
            id: bar
            required property int index
            readonly property real level: dance.levels[index] ?? 0
            x: index * (dance.wide + dance.gap)
            width: dance.wide
            height: dance.height
            Rectangle {
                width: dance.style === "dots" ? Math.min(parent.width + 1, 9) : parent.width
                height: dance.style === "dots" ? width : Math.max(width, parent.height * bar.level * (dance.style === "candles" ? 0.72 : 1))
                radius: dance.style === "candles" ? Math.min(2, width / 3) : width / 2
                y: dance.style === "mirror" ? (parent.height - height) / 2 : dance.style === "dots" ? (parent.height - height) * (1 - bar.level) : parent.height - height
                color: dance.style === "candles" ? Theme.wax : dance.colourAt(bar.index / dance.count)
                // The flame. It gets bigger when it's loud.
                Rectangle {
                    visible: dance.style === "candles" && Theme.flames && bar.level > 0.03
                    anchors { bottom: parent.top; bottomMargin: 1; horizontalCenter: parent.horizontalCenter }
                    width: Math.max(2, parent.width * 0.75)
                    height: Math.min(dance.height * 0.26, width * (1 + bar.level * 1.4))
                    radius: width / 2
                    topLeftRadius: 1
                    color: dance.colourAt(bar.index / dance.count)
                }
            }
        }
    }
    Shape {
        visible: dance.style === "wave"
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: 2
            strokeColor: dance.colourAt(0.2)
            fillColor: Qt.alpha(dance.colourAt(0.2), 0.25)
            joinStyle: ShapePath.RoundJoin
            PathPolyline {
                path: {
                    if (dance.style !== "wave")
                        return [];
                    const list = dance.levels;
                    const step = dance.width / Math.max(1, list.length - 1);
                    const top = list.map((level, i) => Qt.point(i * step, dance.height - 2 - level * (dance.height - 4)));
                    return [Qt.point(0, dance.height + 2)].concat(top, [Qt.point(dance.width, dance.height + 2)]);
                }
            }
        }
    }
}
