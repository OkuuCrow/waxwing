// What this is, who made the parts of it, and one joke.

import QtQuick
import Quickshell
import Quickshell.Io
import qs.tokens
import qs.parts

Column {
    id: page
    property int clicks: 0
    property bool tipsy: false
    readonly property var pictures: {
        try {
            return JSON.parse(credits.text() || "[]");
        } catch (problem) {
            return [];
        }
    }
    FileView {
        id: credits
        path: Daemon.hello.share ? Daemon.hello.share + "/data/wallpapers/credits.json" : ""
        printErrors: false
    }

    // Waxwings eat fermented berries and get a bit wobbly. Click the bird
    // five times and the name leans over for a minute.
    function poke() {
        clicks += 1;
        if (clicks >= 5) {
            clicks = 0;
            tipsy = true;
            soberUp.restart();
        }
    }
    Timer {
        id: soberUp
        interval: 60000
        onTriggered: page.tipsy = false
    }

    Row {
        spacing: Theme.s3
        bottomPadding: Theme.s4
        Image {
            width: 96
            height: 96
            sourceSize: Qt.size(192, 192)
            source: "file://" + Quickshell.shellPath("../assets/logo/waxwing-icon.svg")
            Accessible.role: Accessible.Graphic
            Accessible.name: qsTr("The Waxwing logo, a bird with a candle flame for a crest")
            MouseArea { anchors.fill: parent; onClicked: page.poke() }
        }
        Image {
            anchors.verticalCenter: parent.verticalCenter
            height: 62
            width: Math.round(height * 1218 / 390)
            sourceSize: Qt.size(width * 2, height * 2)
            source: "file://" + Quickshell.shellPath("../assets/logo/waxwing-wordmark.svg")
            transformOrigin: Item.BottomLeft
            rotation: page.tipsy ? 9 : 0
            Behavior on rotation { NumberAnimation { duration: Theme.open * 5; easing.type: Easing.InOutQuad } }
        }
    }

    component Fact: Row {
        property string name: ""
        property string value: ""
        width: page.width
        height: Math.max(words.implicitHeight, title.implicitHeight) + Theme.s1 * 2
        Label { id: title; width: Math.round(120 * Theme.scale); text: parent.name; soft: true }
        Label { id: words; width: parent.width - title.width; text: parent.value; wrapMode: Text.WordWrap }
    }
    Fact { name: qsTr("Version"); value: Daemon.hello.version ?? "" }
    Fact { name: "niri"; value: Daemon.hello.niri[0] > 0 ? Daemon.hello.niri[0] + "." + String(Daemon.hello.niri[1]).padStart(2, "0") : qsTr("Not running") }
    Fact { name: qsTr("Licence"); value: qsTr("GPL 3.0 or later. The logo is CC BY-SA 4.0.") }
    Fact { name: qsTr("Made by"); value: qsTr("Designed and built by OkuuCrow and checked with AI.") }

    Section {
        width: parent.width
        title: qsTr("Thanks to")
    }
    Fact { name: qsTr("Compositor"); value: qsTr("niri, by Ivan Molodetskikh and contributors. Waxwing is not an official niri project.") }
    Fact { name: qsTr("Shell toolkit"); value: qsTr("Quickshell, by outfoxxed and contributors.") }
    Fact { name: qsTr("Logo"); value: qsTr("The flame and the candle are adapted from the niri logo, CC BY-SA 4.0. The lettering is Cherry Bomb One, SIL Open Font License.") }
    Fact { name: qsTr("Fonts"); value: qsTr("Atkinson Hyperlegible Next and Mono, by the Braille Institute, SIL Open Font License.") }

    Section {
        visible: page.pictures.length > 0
        width: parent.width
        title: qsTr("Wallpapers")
    }
    Repeater {
        model: page.pictures
        ListItem {
            required property var modelData
            x: -Theme.s2 - 2
            width: page.width + Theme.s2 * 2 + 2
            title: modelData.title
            detail: qsTr("%1, %2").arg(modelData.by).arg(modelData.licence)
            Accessible.description: qsTr("Opens the photo's page")
            onClicked: Daemon.ask("open", { path: modelData.source })
        }
    }
}
