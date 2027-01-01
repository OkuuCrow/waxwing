// The flame from the logo, made simple enough to read when it's tiny.

import QtQuick
import qs.tokens

Image {
    property color color: Theme.tip
    width: 7
    height: 8
    sourceSize: Qt.size(width * 2 * Screen.devicePixelRatio, height * 2 * Screen.devicePixelRatio)
    source: "data:image/svg+xml;utf8," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 14 16"><path fill="#' + color.toString().slice(-6)
        + '" d="M3 .8C1.4 1 1.3 4 1.2 7.500 1 12.500 3.500 15.300 7 15.300 10.800 15.300 13 12.700 12.900 9.300 12.800 5.500 7 .300 3 .800Z"/></svg>')
}
