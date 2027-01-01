// USB sticks and memory cards.

import QtQuick
import qs.tokens
import qs.parts

Panel {
    id: panel
    name: "drives"
    panelWidth: Math.round(320 * Theme.scale)
    property string words: ""
    onOpened: words = ""

    Column {
        width: parent.width
        Repeater {
            model: Daemon.drives
            ListItem {
                id: drive
                required property var modelData
                width: parent.width
                icon: "usb"
                title: modelData.name
                detail: Format.size(modelData.size, 0) + (modelData.mount ? ", " + qsTr("open") : "")
                onClicked: Daemon.ask("drives.open", { device: modelData.device }, (answer, error) => {
                    if (error)
                        panel.words = error;
                    else
                        Shell.panel = "";
                })
                IconButton {
                    icon: "chevron-up"
                    label: qsTr("Eject %1").arg(drive.modelData.name)
                    onClicked: {
                        const name = drive.modelData.name;
                        panel.words = qsTr("Finishing up...");
                        Daemon.ask("drives.eject", { device: drive.modelData.device }, (answer, error) => {
                            panel.words = error || qsTr("You can take out %1 now.").arg(name);
                        });
                    }
                    // The line under the arrow makes it an eject sign.
                    Rectangle { width: 10; height: 1.5; radius: 1; color: Theme.ink; anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: 5 } }
                }
            }
        }
        Empty {
            visible: Daemon.drives.length === 0 && panel.words === ""
            width: parent.width
            text: qsTr("Plug in a USB stick or a card and it shows up here.")
        }
        Label {
            visible: panel.words !== ""
            width: parent.width
            leftPadding: Theme.s2
            topPadding: Theme.s2
            wrapMode: Text.WordWrap
            text: panel.words
        }
    }
}
