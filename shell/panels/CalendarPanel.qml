// The full calendar: a month, the chosen day's events, timers and world clocks.
//
// Keys: arrows move a day, Page Up and Page Down a month, Home is today,
// n adds an event, / jumps to a date.

import QtQuick
import Quickshell
import qs.tokens
import qs.parts

Panel {
    id: panel
    name: "calendar"
    panelWidth: Math.round(660 * Math.max(1, Theme.scale * 0.92))

    property date today: new Date()
    property date chosen: new Date()
    // The first day of the month that's showing.
    property date month: new Date(today.getFullYear(), today.getMonth(), 1)
    property bool yearView: false
    property var events: []

    onOpened: {
        today = new Date();
        choose(today);
        load();
        keys.forceActiveFocus();
    }

    // ---- Dates
    // "2026-12-30", in local time (toISOString would use UTC).
    function text(date) {
        return Qt.formatDate(date, "yyyy-MM-dd");
    }
    function plusDays(date, days) {
        return new Date(date.getFullYear(), date.getMonth(), date.getDate() + days);
    }
    function choose(date) {
        chosen = date;
        month = new Date(date.getFullYear(), date.getMonth(), 1);
    }
    function moveMonth(by) {
        // Keep the day number, but the 31st becomes the 28th in February.
        const last = new Date(month.getFullYear(), month.getMonth() + by + 1, 0).getDate();
        choose(new Date(month.getFullYear(), month.getMonth() + by, Math.min(chosen.getDate(), last)));
    }

    // 0 is Sunday, like in JavaScript dates.
    readonly property int firstDay: {
        const choice = Config.v["calendar.first_day"];
        return { monday: 1, sunday: 0, saturday: 6 }[choice] ?? Qt.locale().firstDayOfWeek % 7;
    }
    // The first square of the grid, usually in the month before.
    readonly property date gridStart: plusDays(month, -((month.getDay() - firstDay + 7) % 7))

    // ---- Events
    property string loadedFor: ""
    onGridStartChanged: load()
    function load() {
        loadedFor = text(gridStart);
        const asked = loadedFor;
        Daemon.ask("calendar.events", { from: text(gridStart), to: text(plusDays(gridStart, 41)) }, answer => {
            if (asked === loadedFor)
                events = answer ?? [];
        });
    }
    Connections {
        target: Daemon
        function onHappened(name, data) {
            if (name === "calendar_changed")
                panel.load();
        }
    }
    // Does this event touch this day? Dates as text sort the right way.
    function touches(event, day) {
        const first = event.start.slice(0, 10);
        let last = event.end.slice(0, 10);
        // Something that ends at midnight isn't really on the next day.
        if (event.end.endsWith("T00:00") && last > first)
            last = text(plusDays(new Date(event.end), -1));
        return first <= day && day <= last;
    }
    function on(date) {
        const day = text(date);
        return events.filter(event => touches(event, day));
    }
    // Every calendar gets its own colour from the palette.
    readonly property var calendars: Array.from(new Set(events.map(event => event.calendar))).sort()
    function colorOf(calendar) {
        const colors = [Theme.ink, Theme.tail, Theme.good, Theme.hot, Theme.inkSoft];
        return colors[Math.max(0, calendars.indexOf(calendar)) % colors.length];
    }

    Item {
        id: keys
        width: parent.width
        height: Math.max(leftSide.height, rightSide.height)
        focus: true
        activeFocusOnTab: true
        Accessible.role: Accessible.Grouping
        Accessible.name: qsTr("Calendar, %1").arg(panel.chosen.toLocaleDateString(Qt.locale(), Locale.LongFormat))
        Keys.onPressed: event => {
            const moves = { [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_Up]: -7, [Qt.Key_Down]: 7 };
            if (moves[event.key] !== undefined)
                panel.choose(panel.plusDays(panel.chosen, moves[event.key]));
            else if (event.key === Qt.Key_PageUp)
                panel.moveMonth(-1);
            else if (event.key === Qt.Key_PageDown)
                panel.moveMonth(1);
            else if (event.key === Qt.Key_Home || event.key === Qt.Key_T)
                panel.choose(panel.today);
            else if (event.key === Qt.Key_N)
                addBox.focusNow();
            else if (event.key === Qt.Key_Slash || event.key === Qt.Key_J)
                jumpBox.focusNow();
            else
                return;
            event.accepted = true;
        }

        // ================================================= the month
        Column {
            id: leftSide
            width: Math.round(parent.width * 0.47)
            spacing: Theme.s2

            Item {
                width: parent.width
                height: Theme.control
                Btn {
                    flat: true
                    // The name lines up with the numbers under it.
                    x: -4
                    text: panel.yearView ? String(panel.month.getFullYear()) : Qt.locale().standaloneMonthName(panel.month.getMonth()) + " " + panel.month.getFullYear()
                    onClicked: panel.yearView = !panel.yearView
                    Accessible.description: qsTr("Shows the whole year")
                }
                Row {
                    anchors.right: parent.right
                    IconButton { icon: "chevron-left"; label: qsTr("Previous"); onClicked: panel.yearView ? panel.moveMonth(-12) : panel.moveMonth(-1) }
                    Btn { text: qsTr("Today"); flat: true; onClicked: { panel.yearView = false; panel.choose(new Date()); } }
                    IconButton { icon: "chevron-right"; label: qsTr("Next"); onClicked: panel.yearView ? panel.moveMonth(12) : panel.moveMonth(1) }
                }
            }

            // ---- Twelve months to pick from
            Grid {
                visible: panel.yearView
                columns: 3
                width: parent.width
                Repeater {
                    model: panel.yearView ? 12 : 0
                    Btn {
                        required property int index
                        width: leftSide.width / 3
                        height: 58
                        flat: true
                        text: Qt.locale().standaloneMonthName(index, Locale.ShortFormat)
                        primary: false
                        onClicked: {
                            panel.choose(new Date(panel.month.getFullYear(), index, 1));
                            panel.yearView = false;
                        }
                        Rectangle {
                            visible: parent.index === panel.today.getMonth() && panel.month.getFullYear() === panel.today.getFullYear()
                            anchors { bottom: parent.bottom; bottomMargin: 14; horizontalCenter: parent.horizontalCenter }
                            width: 14
                            height: 2
                            color: Theme.tip
                        }
                    }
                }
            }

            // ---- The days
            Column {
                id: grid
                visible: !panel.yearView
                width: parent.width
                readonly property bool numbers: Config.v["calendar.week_numbers"] ?? false
                // The new month slides in from the side it comes from.
                property real shown: panel.month.getTime()
                property real shift: 0
                onShownChanged: {
                    if (Theme.still || last === 0) {
                        last = shown;
                        return;
                    }
                    slide.from = shown > last ? 60 : -60;
                    last = shown;
                    slide.restart();
                }
                property real last: 0
                Component.onCompleted: last = shown
                opacity: 1 - Math.min(1, Math.abs(shift) / 60)
                transform: Translate { x: grid.shift }
                NumberAnimation { id: slide; target: grid; property: "shift"; to: 0; duration: Theme.ms(260); easing.type: Easing.OutCubic }
                readonly property real cell: (width - (numbers ? 26 : 0)) / 7
                Row {
                    x: grid.numbers ? 26 : 0
                    Repeater {
                        model: 7
                        Label {
                            required property int index
                            width: grid.cell
                            height: 22
                            horizontalAlignment: Text.AlignHCenter
                            soft: true
                            small: true
                            text: Qt.locale().standaloneDayName((panel.firstDay + index) % 7, Locale.ShortFormat).slice(0, 3)
                        }
                    }
                }
                Repeater {
                    model: 6
                    Row {
                        id: week
                        required property int index
                        readonly property date monday: panel.plusDays(panel.gridStart, index * 7)
                        Label {
                            visible: grid.numbers
                            width: 26
                            height: grid.cell * 0.86
                            soft: true
                            small: true
                            mono: true
                            text: panel.weekNumber(week.monday)
                        }
                        Repeater {
                            model: 7
                            DayCell {
                                required property int index
                                width: grid.cell
                                height: Math.round(grid.cell * 0.86)
                                day: panel.plusDays(week.monday, index)
                                inMonth: day.getMonth() === panel.month.getMonth()
                                isToday: panel.text(day) === panel.text(panel.today)
                                isChosen: panel.text(day) === panel.text(panel.chosen)
                                birthday: (Config.v["calendar.birthday"] ?? "") === Qt.formatDate(day, "MM-dd")
                                dots: panel.on(day).slice(0, 3).map(event => panel.colorOf(event.calendar))
                                onClicked: {
                                    panel.chosen = day;
                                    if (!inMonth)
                                        panel.choose(day);
                                    keys.forceActiveFocus();
                                }
                            }
                        }
                    }
                }
                WheelHandler {
                    property real turned: 0
                    onWheel: event => {
                        turned += event.angleDelta.y;
                        if (Math.abs(turned) >= 120) {
                            panel.moveMonth(turned > 0 ? -1 : 1);
                            turned = 0;
                        }
                    }
                }
            }
            Field {
                id: jumpBox
                width: parent.width
                hint: qsTr("Go to a date, like \"in 6 weeks\"")
                Keys.onEscapePressed: keys.forceActiveFocus()
                onAccepted: words => Daemon.ask("calendar.jump", { text: words }, day => {
                    if (!day) {
                        jumpNote.visible = true;
                        return;
                    }
                    jumpNote.visible = false;
                    text = "";
                    panel.yearView = false;
                    // Noon, so a clock change can't push it to another day.
                    panel.choose(new Date(day + "T12:00"));
                    keys.forceActiveFocus();
                })
                onEdited: jumpNote.visible = false
            }
            Label {
                id: jumpNote
                visible: false
                soft: true
                small: true
                text: qsTr("I don't know that date. Try \"3 mar\" or \"next friday\".")
            }
        }

        // ================================================= the chosen day
        Column {
            id: rightSide
            anchors.right: parent.right
            width: parent.width - leftSide.width - Theme.s4 * 1.5
            spacing: Theme.s2

            Label {
                width: parent.width
                height: Theme.control
                heading: true
                text: panel.chosen.toLocaleDateString(Qt.locale(), Qt.locale().name.startsWith("en_US") ? "dddd, MMMM d" : "dddd d MMMM")
            }
            ScrollBox {
                width: parent.width
                height: Math.min(contentHeight, 190)
                Column {
                    width: parent.width
                    Repeater {
                        model: panel.on(panel.chosen)
                        EventRow {
                            required property var modelData
                            width: rightSide.width
                            event: modelData
                            color_: panel.colorOf(modelData.calendar)
                        }
                    }
                    Label {
                        visible: panel.on(panel.chosen).length === 0
                        height: Theme.control
                        soft: true
                        text: qsTr("Nothing on this day.")
                    }
                }
            }
            Field {
                id: addBox
                width: parent.width
                hint: qsTr("Add something, like \"dentist 3pm for 45m\"")
                property var found: null
                Keys.onEscapePressed: {
                    text = "";
                    found = null;
                    keys.forceActiveFocus();
                }
                // Show what we understood before anything is saved.
                onEdited: words => {
                    if (words.trim() === "") {
                        found = null;
                        return;
                    }
                    Daemon.ask("calendar.understand", { text: words, day: panel.text(panel.chosen) }, (answer, error) => {
                        if (addBox.text === words)
                            found = answer;
                    });
                }
                onAccepted: words => Daemon.ask("calendar.add", { text: words, day: panel.text(panel.chosen) }, (answer, error) => {
                    addNote.problem = error ?? "";
                    if (!answer)
                        return;
                    text = "";
                    found = null;
                    panel.choose(new Date(answer.start));
                    keys.forceActiveFocus();
                })
            }
            Label {
                id: addNote
                property string problem: ""
                visible: text !== ""
                width: parent.width
                small: true
                soft: true
                wrapMode: Text.WordWrap
                text: addBox.found ? panel.describe(addBox.found) + ". " + qsTr("Press Enter to save.") : addBox.text !== "" ? problem : ""
            }

            Item { width: 1; height: Theme.s1 }
            Hairline { width: parent.width }
            Timers { width: parent.width }
            Hairline { width: parent.width; visible: clocks.visible }
            WorldClocks { id: clocks; width: parent.width; showing: panel.wanted }
        }
    }

    // "dentist, Friday 1 January, 3:00 PM to 3:45 PM, every week"
    function describe(event) {
        const start = new Date(event.start);
        const parts = [event.title, start.toLocaleDateString(Qt.locale(), "dddd d MMMM")];
        parts.push(event.all_day ? qsTr("all day") : qsTr("%1 to %2").arg(Format.time(start)).arg(Format.time(new Date(event.end))));
        if (event.repeat)
            parts.push({ "FREQ=DAILY": qsTr("every day"), "FREQ=WEEKLY": qsTr("every week"), "FREQ=MONTHLY": qsTr("every month"), "FREQ=YEARLY": qsTr("every year") }[event.repeat] ?? qsTr("every weekday"));
        return parts.join(", ");
    }

    // The ISO way: week 1 is the one with the first Thursday in it.
    function weekNumber(date) {
        const thursday = plusDays(date, 3 - (date.getDay() + 6) % 7);
        const first = new Date(thursday.getFullYear(), 0, 4);
        const days = Math.round((thursday - first) / 86400000);
        return 1 + Math.round((days - 3 + (first.getDay() + 6) % 7) / 7);
    }
}
