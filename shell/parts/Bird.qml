// The one-colour logo, tinted to match. It sleeps during Do Not Disturb.

import QtQuick
import Quickshell
import Quickshell.Io
import qs.tokens

Image {
    id: bird
    property bool asleep: false
    property color color: Theme.ink
    property int size: 18

    width: size
    height: size
    sourceSize: Qt.size(size * Screen.devicePixelRatio, size * Screen.devicePixelRatio)
    source: {
        const svg = file.text();
        return svg ? "data:image/svg+xml;utf8," + encodeURIComponent(svg.split("#241f1c").join("#" + color.toString().slice(-6))) : "";
    }

    FileView {
        id: file
        path: Quickshell.shellPath("../assets/logo/" + (bird.asleep ? "waxwing-symbolic-asleep.svg" : "waxwing-symbolic.svg"))
        blockLoading: true
    }
}
