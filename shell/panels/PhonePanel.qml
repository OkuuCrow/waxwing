// Your phone, through KDE Connect. You can also drop a file here to send it.

import QtQuick
import qs.tokens
import qs.parts

Panel {
    id: panel
    name: "phone"
    panelWidth: Math.round(320 * Theme.scale)
    property var phones: []
    property string words: ""
    property bool looking: false
    function look() {
        looking = true;
        Daemon.ask("phones", {}, (answer, error) => {
            looking = false;
            phones = answer ?? [];
            words = error ?? "";
        });
    }
    function tell(phone, what, done, file) {
        Daemon.ask("phone", { id: phone.id, what: what, file: file ?? "" }, (answer, error) => words = error || done);
    }
    onOpened: {
        words = "";
        look();
    }

    Column {
        width: parent.width
        spacing: Theme.s1
        Repeater {
            model: panel.phones
            Column {
                id: phone
                required property var modelData
                width: parent.width
                ListItem {
                    width: parent.width
                    clickable: false
                    icon: "phone"
                    title: phone.modelData.name
                    detail: phone.modelData.battery === null ? "" : qsTr("Battery %1%").arg(phone.modelData.battery) + (phone.modelData.charging ? ", " + qsTr("charging") : "")
                }
                Row {
                    spacing: Theme.s1
                    Btn { flat: true; icon: "bell"; text: qsTr("Make it ring"); onClicked: panel.tell(phone.modelData, "ring", qsTr("It should be ringing now.")) }
                    Btn { flat: true; icon: "clipboard"; text: qsTr("Send what I copied"); onClicked: panel.tell(phone.modelData, "clipboard", qsTr("Sent.")) }
                }
                DropArea {
                    width: parent.width
                    height: Theme.control * 2
                    onDropped: drop => {
                        for (const url of drop.urls)
                            panel.tell(phone.modelData, "send", qsTr("Sent."), decodeURIComponent(String(url).replace("file://", "")));
                    }
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: Theme.s1
                        radius: Theme.radiusField
                        color: parent.containsDrag ? Theme.raised : "transparent"
                        border.width: 1
                        border.color: parent.containsDrag ? Theme.inkSoft : Theme.line
                        Label { anchors.centerIn: parent; soft: true; text: qsTr("Drop a file here to send it") }
                    }
                }
            }
        }
        Empty {
            visible: panel.phones.length === 0 && panel.words === ""
            width: parent.width
            text: panel.looking ? qsTr("Looking for your phone...") : qsTr("No phone nearby. Pair it in KDE Connect first.")
        }
        Label {
            visible: panel.words !== ""
            width: parent.width
            leftPadding: Theme.s2
            wrapMode: Text.WordWrap
            text: panel.words
        }
    }
}
