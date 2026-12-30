// One of our own icons, in any colour. The names are in assets/icons.

import QtQuick
import qs.tokens
import "IconData.js" as IconData

Image {
    property string name: ""
    property color color: Theme.ink
    property int size: Theme.icon

    width: size
    height: size
    sourceSize: Qt.size(size * Screen.devicePixelRatio, size * Screen.devicePixelRatio)
    // Builds a small SVG with the right colour in it.
    source: {
        const lines = IconData.paths[name];
        if (!lines)
            return "";
        const hex = "#" + color.toString().slice(-6);
        const svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16"><g fill="none" stroke="' + hex
            + '" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round">' + lines.split("COLOR").join(hex) + "</g></svg>";
        return "data:image/svg+xml;utf8," + encodeURIComponent(svg);
    }
}
