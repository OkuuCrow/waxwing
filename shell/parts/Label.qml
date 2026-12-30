// Text in our font. Set soft, small, mono, bold or heading to change it.

import QtQuick
import qs.tokens

Text {
    property bool soft: false
    property bool small: false
    property bool mono: false
    property bool bold: false
    property bool heading: false

    color: soft ? Theme.inkSoft : Theme.ink
    // Plain text, so an app can't sneak pictures or links into the shell.
    textFormat: Text.PlainText
    font.family: mono ? Theme.mono : Theme.font
    font.pixelSize: heading ? Theme.textHeading : small ? Theme.textSmall : Theme.textBody
    font.weight: bold || heading ? Font.DemiBold : Font.Normal
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
}
