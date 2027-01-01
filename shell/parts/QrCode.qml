// Draws a QR code. "rows" is a list of texts made of 0 and 1.
// It's always dark on white, or phones can't read it.

import QtQuick

Rectangle {
    id: code
    property var rows: []
    width: 180
    height: width
    color: "white"
    radius: 4
    onRowsChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        // Phones need an empty edge around the code.
        anchors.fill: parent
        anchors.margins: Math.round(code.width * 0.07)
        onPaint: {
            const pen = getContext("2d");
            pen.reset();
            if (code.rows.length === 0)
                return;
            const size = width / code.rows.length;
            pen.fillStyle = "black";
            code.rows.forEach((row, y) => {
                for (let x = 0; x < row.length; x++) {
                    // A tiny bit bigger, so there are no thin lines between dots.
                    if (row[x] === "1")
                        pen.fillRect(x * size, y * size, size + 0.4, size + 0.4);
                }
            });
        }
    }
}
