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

    // Your own format always shows as you wrote it.
    readonly property string style: own !== "" ? "plain" : Config.v["clock.style"] ?? "roll"
    readonly property string date: clock.date.toLocaleDateString(Qt.locale(), Qt.locale().name.startsWith("en_US") ? "ddd, MMM d" : "ddd d MMM")

    Row {
        spacing: Theme.s2
        height: parent.height
        // The candle is here while a focus timer runs.
        TimerCandle {
            // Not if there's a widget for it already.
            visible: Daemon.timer !== null && !["left", "center", "right"].some(side => (Config.v["bar." + side] ?? []).some(one => one === "focus" || one === "timer"))
            anchors.verticalCenter: parent.verticalCenter
        }
        Label {
            visible: button.own === "" && button.style !== "two"
            text: button.date
            soft: true
            font.pixelSize: Theme.textBar
            elide: Text.ElideNone
            anchors.verticalCenter: parent.verticalCenter
        }
        RollingText {
            visible: button.style === "roll"
            height: parent.height
            text: visible ? Qt.formatDateTime(clock.date, button.timeFormat) : ""
            color: Theme.lively === 2 ? Theme.blend(Theme.ink, Theme.tail, 0.35) : Theme.ink
        }
        Column {
            visible: button.style === "two"
            anchors.verticalCenter: parent.verticalCenter
            spacing: -2
            Label { anchors.right: parent.right; bold: true; elide: Text.ElideNone; font.pixelSize: Math.round(Theme.textBar * 0.95); text: Qt.formatDateTime(clock.date, button.timeFormat) }
            Label { anchors.right: parent.right; soft: true; elide: Text.ElideNone; font.pixelSize: Math.round(Theme.textBar * 0.8); text: button.date }
        }
        Label {
            visible: button.style === "plain" || button.style === "words"
            text: button.style === "words" ? Format.inWords(clock.date) : Qt.formatDateTime(clock.date, button.own || button.timeFormat)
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
