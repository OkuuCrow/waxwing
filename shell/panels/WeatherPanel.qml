// The forecast: now, the next day hour by hour, and the week.

import QtQuick
import Quickshell
import qs.tokens
import qs.parts

Panel {
    id: panel
    name: "weather"
    panelWidth: Math.round(430 * Theme.scale)
    readonly property var forecast: Daemon.weather
    readonly property var now: forecast?.now ?? null
    readonly property var hours: (forecast?.hours ?? []).slice(0, 24)
    readonly property var days: forecast?.days ?? []
    // All the days share one scale, so you can compare the bars.
    readonly property real low: Math.min(...days.map(day => day.low))
    readonly property real high: Math.max(...days.map(day => day.high))

    Column {
        width: parent.width
        spacing: Theme.s3

        Empty {
            visible: panel.now === null
            width: parent.width
            text: panel.forecast?.problem ?? ((Config.v["weather.on"] ?? false) ? qsTr("Getting the forecast...") : qsTr("The forecast is off. Turn it on and pick a place in Settings."))
        }
        Btn {
            visible: panel.now === null
            anchors.horizontalCenter: parent.horizontalCenter
            text: qsTr("Open settings")
            onClicked: { Shell.panel = ""; Quickshell.execDetached(["waxwing", "settings", "Forecast"]); }
        }

        // ---- Now
        Item {
            visible: panel.now !== null
            width: parent.width
            height: big.height
            Icon {
                id: sky
                name: panel.now ? Sky.icon(panel.now.code, panel.now.day) : ""
                color: Theme.hue(panel.now ? Sky.hue(panel.now.code) : 0)
                size: Math.round(64 * Theme.scale)
                anchors.verticalCenter: parent.verticalCenter
                // It drifts a little, like a cloud.
                SequentialAnimation on x {
                    loops: Animation.Infinite
                    running: panel.wanted && Theme.playful
                    NumberAnimation { to: 5; duration: 2600; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 0; duration: 2600; easing.type: Easing.InOutSine }
                }
            }
            Label {
                id: big
                x: sky.size + Theme.s4
                text: Sky.degrees(panel.now?.temperature)
                font.pixelSize: Math.round(52 * Theme.scale)
            }
            Column {
                anchors { left: big.right; leftMargin: Theme.s3; right: parent.right; verticalCenter: parent.verticalCenter }
                Label { width: parent.width; bold: true; text: panel.now ? Sky.words(panel.now.code) : "" }
                Label { width: parent.width; soft: true; text: panel.forecast?.place ?? "" }
                Label {
                    width: parent.width
                    soft: true
                    small: true
                    text: panel.now ? qsTr("Feels like %1  ·  wind %2  ·  %3% humid").arg(Sky.degrees(panel.now.feels)).arg(Sky.speed(panel.now.wind)).arg(Math.round(panel.now.humidity)) : ""
                }
            }
        }

        // ---- Hour by hour. The line is the temperature and the bars are rain.
        Item {
            id: chart
            visible: panel.hours.length > 1
            width: parent.width
            height: Math.round(120 * Theme.scale)
            readonly property var warm: panel.hours.map(hour => hour.temperature)
            readonly property real lowest: Math.min(...warm) - 1
            readonly property real highest: Math.max(...warm) + 1
            readonly property real step: width / Math.max(1, panel.hours.length)
            Repeater {
                model: panel.hours
                Item {
                    id: hour
                    required property var modelData
                    required property int index
                    readonly property bool named: index % 4 === 0
                    x: index * chart.step
                    width: chart.step
                    height: chart.height
                    Rectangle {
                        anchors { bottom: time.top; bottomMargin: 3; horizontalCenter: parent.horizontalCenter }
                        width: Math.max(2, parent.width * 0.55)
                        height: Math.round(34 * Theme.scale * (hour.modelData.chance ?? 0) / 100)
                        radius: 2
                        color: Qt.alpha(Theme.hue(3), 0.55)
                    }
                    Label {
                        id: time
                        visible: hour.named
                        anchors.bottom: parent.bottom
                        small: true
                        soft: true
                        elide: Text.ElideNone
                        text: hour.index === 0 ? qsTr("now") : Format.time(new Date(hour.modelData.time))
                    }
                    Icon {
                        visible: hour.named
                        size: 14
                        name: Sky.icon(hour.modelData.code, hour.modelData.day)
                        color: Theme.hue(Sky.hue(hour.modelData.code))
                    }
                    Label {
                        visible: hour.named
                        x: 18
                        small: true
                        elide: Text.ElideNone
                        text: Sky.degrees(hour.modelData.temperature)
                    }
                }
            }
            Graph {
                y: Math.round(24 * Theme.scale)
                x: chart.step / 2
                width: chart.width - chart.step
                height: Math.round(38 * Theme.scale)
                count: panel.hours.length
                full: chart.highest - chart.lowest
                values: chart.warm.map(one => one - chart.lowest)
                color: Theme.hue(1)
            }
        }
        Hairline { width: parent.width; visible: panel.days.length > 0 }

        // ---- The week
        Column {
            width: parent.width
            Repeater {
                model: panel.days
                Item {
                    id: day
                    required property var modelData
                    required property int index
                    width: parent.width
                    height: Math.round(28 * Theme.scale)
                    Label {
                        id: name
                        width: Math.round(84 * Theme.scale)
                        anchors.verticalCenter: parent.verticalCenter
                        text: day.index === 0 ? qsTr("Today") : new Date(day.modelData.time + "T12:00").toLocaleDateString(Qt.locale(), "dddd")
                    }
                    Icon {
                        id: picture
                        anchors { left: name.right; verticalCenter: parent.verticalCenter }
                        name: Sky.icon(day.modelData.code, true)
                        color: Theme.hue(Sky.hue(day.modelData.code))
                    }
                    Label {
                        id: chance
                        anchors { left: picture.right; leftMargin: Theme.s1; verticalCenter: parent.verticalCenter }
                        width: Math.round(40 * Theme.scale)
                        small: true
                        soft: true
                        text: day.modelData.chance >= 20 ? day.modelData.chance + "%" : ""
                    }
                    Label {
                        id: cold
                        anchors { left: chance.right; verticalCenter: parent.verticalCenter }
                        width: Math.round(34 * Theme.scale)
                        horizontalAlignment: Text.AlignRight
                        soft: true
                        text: Sky.degrees(day.modelData.low)
                    }
                    Rectangle {
                        id: track
                        anchors { left: cold.right; leftMargin: Theme.s2; right: hot.left; rightMargin: Theme.s2; verticalCenter: parent.verticalCenter }
                        height: 6
                        radius: 3
                        color: Theme.raised
                        readonly property real size: Math.max(1, panel.high - panel.low)
                        Rectangle {
                            x: track.width * (day.modelData.low - panel.low) / track.size
                            width: Math.max(6, track.width * (day.modelData.high - day.modelData.low) / track.size)
                            height: parent.height
                            radius: 3
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0; color: Theme.hue(3) }
                                GradientStop { position: 1; color: Theme.hue(1) }
                            }
                        }
                    }
                    Label {
                        id: hot
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        width: Math.round(34 * Theme.scale)
                        horizontalAlignment: Text.AlignRight
                        text: Sky.degrees(day.modelData.high)
                    }
                }
            }
        }
        Item {
            visible: panel.now !== null
            width: parent.width
            height: Theme.control
            Label {
                anchors { left: parent.left; right: again.left; verticalCenter: parent.verticalCenter }
                small: true
                soft: true
                color: panel.forecast?.problem ? Theme.hot : Theme.inkSoft
                // Their licence asks us to say where it's from.
                text: panel.forecast?.problem ?? qsTr("Weather data by Open-Meteo.com, %1").arg(Format.time(new Date((panel.forecast?.checked ?? 0) * 1000)))
            }
            IconButton { id: again; anchors.right: parent.right; icon: "refresh"; label: qsTr("Look again"); onClicked: Daemon.ask("weather.refresh") }
        }
    }
}
