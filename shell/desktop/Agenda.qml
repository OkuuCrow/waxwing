// What's in your calendar today and for the next few days.

import QtQuick
import qs.tokens
import qs.parts

Card {
    id: card
    property var events: []
    function load() {
        const from = new Date();
        const to = new Date();
        to.setDate(to.getDate() + 4);
        const day = date => Qt.formatDate(date, "yyyy-MM-dd");
        Daemon.ask("calendar.events", { from: day(from), to: day(to) }, answer => {
            // Leave out what's over already.
            events = (answer ?? []).filter(one => one.all_day || new Date(one.end).getTime() > Date.now()).slice(0, 5);
        });
    }
    Component.onCompleted: load()
    Timer { interval: 300000; repeat: true; running: true; onTriggered: card.load() }
    Connections {
        target: Daemon
        function onHappened(name) {
            if (name === "calendar_changed")
                card.load();
        }
    }
    Column {
        width: parent.width
        spacing: Theme.s2
        Repeater {
            model: card.events
            Column {
                id: event
                required property var modelData
                readonly property date start: new Date(modelData.start)
                width: parent.width
                Label { width: parent.width; bold: true; text: event.modelData.title }
                Label {
                    width: parent.width
                    soft: true
                    small: true
                    text: {
                        const today = event.start.toDateString() === new Date().toDateString();
                        const day = today ? qsTr("Today") : event.start.toLocaleDateString(Qt.locale(), "dddd");
                        return event.modelData.all_day ? day : day + ", " + Format.time(event.start);
                    }
                }
            }
        }
        Label { visible: card.events.length === 0; soft: true; text: qsTr("Nothing in the next days.") }
    }
}
