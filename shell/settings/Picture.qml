// A small version of a wallpaper. The daemon makes it, so we never load the
// full size picture.

import QtQuick
import qs.tokens
import qs.parts

Rectangle {
    id: picture
    property string path: ""
    color: Theme.raised
    clip: true
    onPathChanged: load()
    Component.onCompleted: load()

    function load() {
        const asked = path;
        if (asked === "") {
            image.source = "";
            return;
        }
        Daemon.ask("wallpaper.preview", { path: asked }, small => {
            if (asked === picture.path)
                image.source = small ? "file://" + small : "";
        });
    }
    Image {
        id: image
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
}
