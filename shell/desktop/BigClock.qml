// A large clock. It's on a card, so you can read it on any picture.

import QtQuick
import Quickshell
import qs.tokens
import qs.parts

Card {
    width: words.width + Theme.s4 * 2
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Column {
        id: words
        x: Theme.s4 - Theme.s3
        Label {
            text: Format.time(clock.date)
            font.pixelSize: Math.round(72 * Theme.scale)
            font.weight: Font.Normal
        }
        Label {
            text: clock.date.toLocaleDateString(Qt.locale(), Locale.LongFormat)
            font.pixelSize: Theme.textHeading
            soft: true
        }
    }
}
