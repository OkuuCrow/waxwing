// Sleep, Restart and Shut down. The last two ask first, since other people
// can press them while you're away.

import QtQuick
import qs.tokens
import qs.parts

Row {
    id: power
    property string asking: ""      // "", "restart" or "shutdown"
    property string problem: ""
    spacing: Theme.s1
    signal finished     // the password field should get the keyboard back

    function run(what) {
        asking = "";
        problem = "";
        Daemon.ask("power", { what: what }, (answer, error) => problem = error ?? "");
        finished();
    }
    function cancel() {
        asking = "";
        finished();
    }
    Keys.onEscapePressed: cancel()

    Btn {
        visible: power.asking === ""
        flat: true
        icon: "sleep"
        text: qsTr("Sleep")
        onClicked: power.run("sleep")
    }
    Btn {
        visible: power.asking === ""
        flat: true
        icon: "restart"
        text: qsTr("Restart")
        onClicked: {
            power.asking = "restart";
            yes.forceActiveFocus();
        }
    }
    Btn {
        visible: power.asking === ""
        flat: true
        icon: "power"
        text: qsTr("Shut down")
        onClicked: {
            power.asking = "shutdown";
            yes.forceActiveFocus();
        }
    }

    Label {
        visible: power.asking !== ""
        text: power.asking === "restart" ? qsTr("Restart? Unsaved work will be lost.") : qsTr("Shut down? Unsaved work will be lost.")
        leftPadding: Theme.s3
        rightPadding: Theme.s2
        height: Theme.control
    }
    Btn {
        id: yes
        visible: power.asking !== ""
        text: power.asking === "restart" ? qsTr("Restart") : qsTr("Shut down")
        onClicked: power.run(power.asking)
    }
    Btn {
        visible: power.asking !== ""
        flat: true
        text: qsTr("Cancel")
        onClicked: power.cancel()
    }
    Label {
        visible: power.asking === "" && power.problem !== ""
        text: power.problem
        soft: true
        leftPadding: Theme.s2
        height: Theme.control
        width: Math.min(implicitWidth, Theme.control * 16)
    }
}
