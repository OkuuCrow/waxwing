// An app's own icon from the icon theme.

import QtQuick
import Quickshell.Widgets

IconImage {
    property string appId: ""
    property int size: 20
    implicitSize: size
    source: Apps.icon(appId)
    asynchronous: true
}
