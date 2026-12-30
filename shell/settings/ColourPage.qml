// Where the colours come from, with a preview of what you get.

import QtQuick
import qs.tokens
import qs.parts

Column {
    id: page

    ColourStrip { width: parent.width }
    SettingLines {
        width: parent.width
        keys: ["colour.source", "colour.picked"]
    }
    Swatches {
        width: parent.width
        visible: Pages.applies("colour.swatch")
    }
    SettingLines {
        width: parent.width
        keys: ["colour.palette", "colour.pinned", "colour.strength", "colour.high_contrast", "colour.mode",
            "colour.sunrise", "colour.sunset", "colour.latitude", "colour.longitude"]
    }
}
