// The weather outside. Shows up once the forecast is on.
import QtQuick
import qs.tokens
import qs.parts

BarButton {
    id: button
    panel: "weather"
    visible: Config.v["weather.on"] ?? false
    tip: Sky.now ? Daemon.weather.place + "\n" + Sky.words(Sky.now.code) : qsTr("No forecast yet")
    Row {
        spacing: 5
        height: parent.height
        Icon {
            name: Sky.now ? Sky.icon(Sky.now.code, Sky.now.day) : "cloud"
            color: Theme.lively === 0 ? Theme.ink : Theme.hue(Sky.now ? Sky.hue(Sky.now.code) : 3)
            anchors.verticalCenter: parent.verticalCenter
        }
        Label {
            visible: text !== ""
            text: Sky.degrees(Sky.now?.temperature)
            mono: true
            font.pixelSize: Theme.textBar
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
