// One day in the month grid.

import QtQuick
import qs.tokens
import qs.parts

Item {
    id: cell
    property date day
    property bool inMonth: true
    property bool isToday: false
    property bool isChosen: false
    property bool birthday: false
    property var dots: []
    signal clicked

    Accessible.role: Accessible.Cell
    Accessible.name: day.toLocaleDateString(Qt.locale(), Locale.LongFormat)

    Rectangle {
        anchors.centerIn: parent
        width: Math.min(parent.width, parent.height) - 2
        height: width
        radius: Theme.radiusButton
        scale: mouse.pressed ? 0.85 : cell.isToday || cell.isChosen || mouse.containsMouse ? 1 : 0.6
        Behavior on scale { NumberAnimation { duration: Theme.quick; easing.type: Theme.curve; easing.overshoot: 3 } }
        Behavior on color { ColorAnimation { duration: Theme.ms(90) } }
        color: cell.isToday ? Theme.tip : cell.isChosen ? Theme.raised : mouse.containsMouse ? Qt.alpha(Theme.raised, 0.6) : "transparent"
        border.width: cell.isChosen && cell.isToday ? 2 : 0
        border.color: Theme.ink
    }
    Label {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: cell.dots.length > 0 ? -2 : 0
        text: cell.day.getDate()
        bold: cell.isToday || cell.isChosen
        color: cell.isToday ? Theme.tipInk : cell.inMonth ? (Theme.lively === 2 && (cell.day.getDay() === 0 || cell.day.getDay() === 6) ? Theme.blend(Theme.ink, Theme.tip, 0.45) : Theme.ink) : Theme.inkSoft
        opacity: cell.inMonth || cell.isToday ? 1 : 0.55
    }
    Row {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 5 }
        spacing: 3
        Repeater {
            model: cell.dots
            Rectangle {
                required property var modelData
                width: 4
                height: 4
                radius: 2
                color: cell.isToday ? Theme.tipInk : modelData
            }
        }
    }
    // Your birthday gets a candle.
    Icon {
        visible: cell.birthday
        name: "candle"
        size: 12
        color: cell.isToday ? Theme.tipInk : Theme.tail
        anchors { right: parent.right; top: parent.top; margins: 1 }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: cell.clicked()
    }
}
