// A group of settings. Give it names, or a page to show everything on it.

import QtQuick
import qs.tokens
import qs.parts

Column {
    id: lines
    property string page: ""
    property bool always: false        // show ones that do nothing right now too
    property var keys: page ? Pages.keysOn(page).filter(key => !(Pages.info(key)?.hidden ?? false)) : []

    Repeater {
        model: Pages.schema.length > 0 ? lines.keys : []
        SettingLine {
            required property string modelData
            key: modelData
            visible: lines.always || Pages.applies(modelData)
            width: lines.width
        }
    }
}
