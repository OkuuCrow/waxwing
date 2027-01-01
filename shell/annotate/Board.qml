// The picture you draw on. Everything you draw is one item in "shapes", so
// undo only has to take the last one away.
//
// "paper" has the real size of the picture and gets zoomed to fit the window.
// That way the saved picture is exactly as sharp as the original.

import QtQuick
import Quickshell
import qs.tokens
import qs.parts

Item {
    id: board
    property string path: ""
    property string tool: "arrow"
    readonly property var colours: ["#e5484d", "#f5a524", "#30a46c", "#3e8ede", "#ffffff", "#111111"]
    property string colour: colours[0]
    property real thickness: 5
    property var shapes: []
    property string message: ""
    // The part that's left after cropping. Undo can bring back the old one.
    property rect area: Qt.rect(0, 0, picture.implicitWidth, picture.implicitHeight)
    readonly property bool writing: writer.visible
    readonly property bool canUndo: shapes.length > 0
    readonly property real zoom: Math.min(1, width / Math.max(1, area.width), height / Math.max(1, area.height))
    // Lines should look as thick on a big picture as on a small one.
    readonly property real wide: thickness / Math.max(0.01, zoom)

    function add(shape) {
        shapes = shapes.concat([shape]);
        message = "";
    }
    function undo() {
        writer.close();
        const last = shapes[shapes.length - 1];
        if (last?.tool === "crop")
            area = last.before;
        shapes = shapes.slice(0, -1);
    }

    // Makes a file out of it, then does something with it.
    function make(file, then) {
        if (writing)
            writer.finish();
        // The box you're dragging shouldn't be in it.
        hand.shape = null;
        cut.grabToImage(result => {
            if (result.saveToFile(file))
                then();
            else
                message = qsTr("Couldn't save it to %1").arg(file);
        }, Qt.size(Math.round(area.width), Math.round(area.height)));
    }
    function copy() {
        const file = (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/waxwing/edited.png";
        make(file, () => {
            Quickshell.execDetached(["sh", "-c", 'wl-copy --type image/png < "$1"', "sh", file]);
            message = qsTr("Copied.");
        });
    }
    // The original stays as it was.
    function save() {
        const file = path.replace(/\.[a-zA-Z]+$/, "") + " edited.png";
        make(file, () => message = qsTr("Saved as %1").arg(file.split("/").pop()));
    }

    // ---- What's on the screen, zoomed to fit
    Item {
        id: view
        width: board.area.width * board.zoom
        height: board.area.height * board.zoom
        anchors.centerIn: parent

        // This is what gets saved. It only shows the cropped part.
        Item {
            id: cut
            width: board.area.width
            height: board.area.height
            clip: true
            scale: board.zoom
            transformOrigin: Item.TopLeft

            Item {
                id: paper
                x: -board.area.x
                y: -board.area.y
                width: picture.implicitWidth
                height: picture.implicitHeight
                Image {
                    id: picture
                    source: board.path ? "file://" + board.path.split("/").map(encodeURIComponent).join("/") : ""
                    cache: false
                }
                Repeater {
                    // This keeps the old drawings when a new one is added.
                    model: ScriptModel { values: board.shapes }
                    Drawing {
                        required property var modelData
                        shape: modelData
                    }
                }
                // The one you're drawing right now.
                Drawing { shape: hand.shape }
            }
        }

        // The crop box, drawn over it so it never ends up in the picture.
        Rectangle {
            visible: hand.shape?.tool === "crop"
            x: ((hand.shape?.x ?? 0) - board.area.x) * board.zoom
            y: ((hand.shape?.y ?? 0) - board.area.y) * board.zoom
            width: (hand.shape?.width ?? 0) * board.zoom
            height: (hand.shape?.height ?? 0) * board.zoom
            color: Qt.rgba(1, 1, 1, 0.15)
            border.width: 2
            border.color: Theme.tip
        }

        MouseArea {
            id: hand
            anchors.fill: parent
            cursorShape: board.tool === "text" ? Qt.IBeamCursor : Qt.CrossCursor
            property var shape: null
            property var from: ({ x: 0, y: 0 })
            // Turns a place on the screen into a place on the picture.
            function spot(event) {
                const x = Math.max(0, Math.min(width, event.x)) / board.zoom + board.area.x;
                const y = Math.max(0, Math.min(height, event.y)) / board.zoom + board.area.y;
                return { x: x, y: y };
            }
            onPressed: event => {
                if (board.writing) {
                    writer.finish();
                    return;
                }
                from = spot(event);
                if (board.tool === "text") {
                    writer.start(Qt.point(from.x, from.y));
                    return;
                }
                shape = build(from);
            }
            onPositionChanged: event => {
                if (shape)
                    shape = build(spot(event));
            }
            onReleased: {
                const done = shape;
                shape = null;
                if (!done)
                    return;
                const tiny = done.width < 4 / board.zoom && done.height < 4 / board.zoom;
                if (tiny && done.tool !== "pen")
                    return;
                if (done.tool === "crop") {
                    // A copy, because "board.area" alone would follow every change.
                    done.before = Qt.rect(board.area.x, board.area.y, board.area.width, board.area.height);
                    board.area = Qt.rect(Math.round(done.x), Math.round(done.y), Math.max(8, Math.round(done.width)), Math.max(8, Math.round(done.height)));
                }
                board.add(done);
            }
            function build(to) {
                const points = board.tool === "pen" ? (shape?.points ?? [from]).concat([to]) : [from, to];
                return {
                    tool: board.tool, colour: board.colour, wide: board.wide, points: points,
                    x: Math.min(from.x, to.x), y: Math.min(from.y, to.y), width: Math.abs(from.x - to.x), height: Math.abs(from.y - to.y)
                };
            }
        }

        // ---- Where you type
        TextInput {
            id: writer
            visible: false
            property point at: Qt.point(0, 0)
            x: (at.x - board.area.x) * board.zoom
            y: (at.y - board.area.y) * board.zoom - height / 2
            color: board.colour
            font.family: Theme.font
            font.weight: Font.DemiBold
            font.pixelSize: Math.round(board.wide * 5 * board.zoom)
            function start(place) {
                at = place;
                text = "";
                visible = true;
                forceActiveFocus();
            }
            // Give the keyboard back, or Ctrl+Z would go to this field.
            function close() {
                visible = false;
                board.forceActiveFocus();
            }
            function finish() {
                close();
                if (text.trim() !== "")
                    board.add({ tool: "text", colour: board.colour, size: board.wide * 5, text: text, x: at.x, y: at.y });
            }
            onAccepted: finish()
            Keys.onEscapePressed: close()
        }
    }

    component Drawing: Loader {
        property var shape: null
        active: shape !== null && shape.tool !== "crop"
        sourceComponent: shape?.tool === "hide" ? hidden : shape?.tool === "text" ? words : lines
    }
    Component {
        id: lines
        Canvas {
            readonly property var shape: parent.shape
            width: paper.width
            height: paper.height
            onShapeChanged: requestPaint()
            onPaint: {
                if (!shape)
                    return;
                const pen = getContext("2d");
                pen.reset();
                const points = shape.points;
                const end = points[points.length - 1];
                pen.strokeStyle = pen.fillStyle = shape.colour;
                pen.lineWidth = shape.wide;
                pen.lineCap = pen.lineJoin = "round";
                if (shape.tool === "box") {
                    pen.strokeRect(shape.x, shape.y, shape.width, shape.height);
                    return;
                }
                pen.beginPath();
                pen.moveTo(points[0].x, points[0].y);
                let stop = end;
                const angle = Math.atan2(end.y - points[0].y, end.x - points[0].x);
                const head = shape.wide * 4;
                // The line stops inside the head, so its round end doesn't stick out.
                if (shape.tool === "arrow")
                    stop = { x: end.x - Math.cos(angle) * head * 0.7, y: end.y - Math.sin(angle) * head * 0.7 };
                points.slice(1, -1).concat([stop]).forEach(point => pen.lineTo(point.x, point.y));
                pen.stroke();
                if (shape.tool === "arrow") {
                    pen.beginPath();
                    pen.moveTo(end.x, end.y);
                    pen.lineTo(end.x - Math.cos(angle - 0.45) * head, end.y - Math.sin(angle - 0.45) * head);
                    pen.lineTo(end.x - Math.cos(angle + 0.45) * head, end.y - Math.sin(angle + 0.45) * head);
                    pen.closePath();
                    pen.fill();
                }
            }
        }
    }
    Component {
        id: words
        Text {
            readonly property var shape: parent.shape
            x: shape.x
            y: shape.y - height / 2
            text: shape.text
            textFormat: Text.PlainText
            color: shape.colour
            font.family: Theme.font
            font.weight: Font.DemiBold
            font.pixelSize: Math.round(shape.size)
        }
    }
    // Hides a part with big squares. The part behind it is made so small that
    // letters can't be worked out again.
    Component {
        id: hidden
        Item {
            readonly property var shape: parent.shape
            x: shape.x
            y: shape.y
            width: shape.width
            height: shape.height
            ShaderEffectSource {
                anchors.fill: parent
                sourceItem: picture
                sourceRect: Qt.rect(parent.shape.x, parent.shape.y, parent.shape.width, parent.shape.height)
                textureSize: Qt.size(Math.max(1, Math.round(parent.width / 28)), Math.max(1, Math.round(parent.height / 28)))
                smooth: false
            }
        }
    }
}
