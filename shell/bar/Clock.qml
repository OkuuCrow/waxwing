// The date and time. Click for the calendar, right-click to copy the date.

import QtQuick
import Quickshell
import qs.tokens
import qs.parts

BarButton {
    id: button
    panel: "calendar"
    tip: clock.date.toLocaleDateString(Qt.locale(), Locale.LongFormat)
    onRightClicked: menu.openAt(button)

    SystemClock {
        id: clock
        precision: Config.v["clock.seconds"] ? SystemClock.Seconds : SystemClock.Minutes
    }
    readonly property string own: Config.v["clock.format"] ?? ""
    readonly property string timeFormat: {
        const seconds = Config.v["clock.seconds"] ? ":ss" : "";
        return Format.hours24 ? "HH:mm" + seconds : "h:mm" + seconds + " AP";
    }

    Row {
        spacing: Theme.s2
        height: parent.height
        // The candle is here while a focus timer runs.
        TimerCandle {
            visible: Daemon.timer !== null
            anchors.verticalCenter: parent.verticalCenter
        }
        Label {
            visible: button.own === ""
            text: clock.date.toLocaleDateString(Qt.locale(), Qt.locale().name.startsWith("en_US") ? "ddd, MMM d" : "ddd d MMM")
            soft: true
            font.pixelSize: Theme.textBar
            elide: Text.ElideNone
            anchors.verticalCenter: parent.verticalCenter
        }
        Label {
            text: Qt.formatDateTime(clock.date, button.own || button.timeFormat)
            font.pixelSize: Theme.textBar
            bold: true
            elide: Text.ElideNone
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    Menu {
        id: menu
        items: {
            const date = clock.date;
            const formats = [Qt.formatDate(date, "yyyy-MM-dd"), date.toLocaleDateString(Qt.locale(), Locale.ShortFormat), date.toLocaleDateString(Qt.locale(), Locale.LongFormat), Qt.formatDateTime(date, "yyyy-MM-dd HH:mm"), String(Math.floor(date.getTime() / 1000))];
            return formats.map(text => ({ text: text, icon: "copy", run: () => Daemon.ask("copy", { text: text }) }));
        }
    }
}
