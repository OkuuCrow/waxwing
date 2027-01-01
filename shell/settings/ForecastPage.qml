// Where the forecast is for. Nothing goes online before you search here.

import QtQuick
import qs.tokens
import qs.parts

Column {
    id: page
    readonly property string place: Config.v["weather.place"] ?? ""
    property var found: null
    property string problem: ""
    property bool looking: false

    function search(words) {
        if (words.trim().length < 2)
            return;
        looking = true;
        problem = "";
        Daemon.ask("weather.find", { name: words }, (answer, error) => {
            looking = false;
            problem = error ?? "";
            found = answer;
        });
    }

    Section {
        width: parent.width
        topPadding: 0
        title: qsTr("Place")
        help: page.place ? qsTr("The forecast is for %1.").arg(page.place) : qsTr("Type a town. The name is sent to open-meteo.com to find it.")
    }
    Row {
        width: parent.width
        spacing: Theme.s2
        Field {
            id: box
            width: Math.min(parent.width - go.width - Theme.s2, Math.round(340 * Theme.scale))
            hint: qsTr("Like Lisbon")
            label: qsTr("Find a place")
            onAccepted: words => page.search(words)
        }
        Btn { id: go; text: page.looking ? qsTr("Looking...") : qsTr("Find"); enabled: !page.looking; onClicked: page.search(box.text) }
    }
    Column {
        width: parent.width
        topPadding: Theme.s1
        Repeater {
            model: page.found ?? []
            ListItem {
                required property var modelData
                x: -Theme.s2
                width: page.width + Theme.s2 * 2
                title: modelData.name
                detail: modelData.detail
                icon: "globe"
                onClicked: {
                    Daemon.ask("weather.set", { name: modelData.name, latitude: modelData.latitude, longitude: modelData.longitude });
                    page.found = null;
                    box.text = "";
                }
            }
        }
    }
    Label {
        visible: text !== ""
        width: parent.width
        wrapMode: Text.WordWrap
        color: page.problem ? Theme.hot : Theme.inkSoft
        text: page.problem || (page.found !== null && page.found.length === 0 ? qsTr("No place with that name.") : "")
    }
    SettingLines { width: parent.width; page: "Forecast" }
    Label {
        width: parent.width
        topPadding: Theme.s2
        soft: true
        wrapMode: Text.WordWrap
        text: qsTr("Put the weather on the bar from the Bar page. On the Wallpaper page you can make it snow on your desktop when it snows outside. Weather data by Open-Meteo.com, CC BY 4.0.")
    }
}
