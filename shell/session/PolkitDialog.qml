// The window that asks for a password. flow is one question from polkit.

import QtQuick
import qs.tokens
import qs.parts

Dialog {
    id: dialog
    title: qsTr("Password needed")
    boxWidth: Math.round(400 * Theme.scale)

    property var flow: null
    property bool checking: false
    clickAway: false

    onDismissed: flow?.cancelAuthenticationRequest()
    onShownChanged: if (shown) field.focusNow()
    onFlowChanged: checking = false

    // pkexec writes the program inside the message, like `/usr/bin/apt'.
    readonly property string command: flow?.message.match(/[`'"‘“](\/[^`'"’”]+)['"’”]/)?.[1] ?? ""
    readonly property string wrong: {
        if (!flow || checking)
            return "";
        if (flow.supplementaryMessage && flow.supplementaryIsError)
            return flow.supplementaryMessage;
        return flow.failed ? qsTr("That wasn't it. Try again.") : "";
    }

    function send() {
        if (!flow?.isResponseRequired)
            return;
        checking = true;
        const answer = field.text;
        field.text = "";
        flow.submit(answer);
    }
    Connections {
        target: dialog.flow
        // Polkit asks again after a wrong password.
        function onIsResponseRequiredChanged() {
            if (dialog.flow?.isResponseRequired) {
                dialog.checking = false;
                field.focusNow();
            }
        }
        function onAuthenticationFailed() {
            dialog.checking = false;
        }
    }

    Column {
        width: parent.width
        spacing: Theme.s2

        Row {
            width: parent.width
            spacing: Theme.s3
            Icon {
                id: symbol
                name: "lock"
                color: Theme.inkSoft
                y: 2
            }
            Label {
                width: parent.width - symbol.width - parent.spacing
                text: dialog.flow?.message ?? ""
                bold: true
                wrapMode: Text.WordWrap
                maximumLineCount: 8
            }
        }
        // Exactly what is asking, so you can tell if it's what you expected.
        Label {
            x: symbol.width + Theme.s3
            width: parent.width - x
            text: [dialog.command, dialog.flow?.actionId].filter(line => line).join("\n")
            mono: true
            small: true
            soft: true
            wrapMode: Text.WrapAnywhere
            maximumLineCount: 4
        }
        Item { width: 1; height: Theme.s1 }

        // More than one person may be allowed to say yes.
        Choice {
            readonly property var people: Array.from(dialog.flow?.identities ?? []).filter(who => !who.isGroup)
            visible: people.length > 1
            width: parent.width
            label: qsTr("Who")
            options: people.map(who => ({ value: who.id, label: who.displayName || who.string }))
            current: dialog.flow?.selectedIdentity?.id
            onPicked: id => dialog.flow.selectedIdentity = people.find(who => who.id === id)
        }
        Label {
            readonly property var who: dialog.flow?.selectedIdentity
            width: parent.width
            text: who ? qsTr("Password for %1").arg(who.displayName || who.string) : qsTr("Password")
            soft: true
            small: true
        }
        Field {
            id: field
            width: parent.width
            secret: !(dialog.flow?.responseVisible ?? false)
            label: dialog.flow?.inputPrompt.replace(/:\s*$/, "") || qsTr("Password")
            hint: dialog.checking ? qsTr("Checking") : ""
            onAccepted: dialog.send()
        }
        Label {
            width: parent.width
            visible: text !== ""
            text: dialog.wrong || (dialog.flow?.supplementaryMessage ?? "")
            soft: dialog.wrong === ""
            wrapMode: Text.WordWrap
            Accessible.role: Accessible.AlertMessage
        }
        Item { width: 1; height: Theme.s1 }
        Row {
            anchors.right: parent.right
            spacing: Theme.s2
            Btn {
                text: qsTr("Cancel")
                flat: true
                onClicked: dialog.dismissed()
            }
            Btn {
                text: qsTr("Allow")
                primary: true
                enabled: !dialog.checking
                onClicked: dialog.send()
            }
        }
    }
}
