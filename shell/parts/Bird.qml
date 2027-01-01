// The one-colour logo, tinted to match. It sleeps during Do Not Disturb.

import QtQuick
import Quickshell
import Quickshell.Io
import qs.tokens

Image {
    id: bird
    property bool asleep: false
    property color color: Theme.ink
    // The crest is the flame from niri's logo, so it can have its own colour.
    property color crest: color
    property int size: 18

    width: size
    height: size
    sourceSize: Qt.size(size * Screen.devicePixelRatio, size * Screen.devicePixelRatio)
    source: {
        const svg = file.text();
        const code = one => "#" + one.toString().slice(-6);
        return svg ? "data:image/svg+xml;utf8," + encodeURIComponent(svg.split("#241f1c").join(code(color)).replace("<path", '<path fill="' + code(crest) + '"')) : "";
    }

    FileView {
        id: file
        path: Quickshell.shellPath("../assets/logo/" + (bird.asleep ? "waxwing-symbolic-asleep.svg" : "waxwing-symbolic.svg"))
        blockLoading: true
    }
}
