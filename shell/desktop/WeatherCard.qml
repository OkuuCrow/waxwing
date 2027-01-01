// The weather now and for the next few days.

import QtQuick
import qs.tokens
import qs.parts

Card {
    id: card
    wide: Math.round(280 * Theme.scale)
    readonly property var now: Sky.now
    Column {
        width: parent.width
        spacing: Theme.s2
        Row {
            visible: card.now !== null
            spacing: Theme.s3
            Icon { name: card.now ? Sky.icon(card.now.code, card.now.day) : ""; size: Math.round(46 * Theme.scale); color: Theme.hue(card.now ? Sky.hue(card.now.code) : 0); anchors.verticalCenter: parent.verticalCenter }
            Label { text: Sky.degrees(card.now?.temperature); font.pixelSize: Math.round(40 * Theme.scale); anchors.verticalCenter: parent.verticalCenter }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Label { text: Daemon.weather?.place ?? "" }
                Label { soft: true; small: true; text: card.now ? Sky.words(card.now.code) : "" }
            }
        }
        Row {
            id: days
            width: parent.width
            Repeater {
                model: (Daemon.weather?.days ?? []).slice(1, 6)
                Column {
                    id: day
                    required property var modelData
                    width: days.width / 5
                    spacing: 2
                    Label { anchors.horizontalCenter: parent.horizontalCenter; small: true; soft: true; text: new Date(day.modelData.time + "T12:00").toLocaleDateString(Qt.locale(), "ddd") }
                    Icon { anchors.horizontalCenter: parent.horizontalCenter; name: Sky.icon(day.modelData.code, true); color: Theme.hue(Sky.hue(day.modelData.code)) }
                    Label { anchors.horizontalCenter: parent.horizontalCenter; small: true; text: Sky.degrees(day.modelData.high) }
                }
            }
        }
        Label {
            width: parent.width
            small: true
            soft: true
            text: card.now ? "Open-Meteo.com" : qsTr("Turn on the forecast in Settings.")
        }
    }
}
