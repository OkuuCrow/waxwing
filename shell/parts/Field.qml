// A box to type in. "accepted" fires on Enter, "edited" on every change.

import QtQuick
import qs.tokens

Rectangle {
    id: field
    property alias text: input.text
    property alias input: input
    property string hint: ""
    property string label: hint
    property bool secret: false
    property bool mono: false
    signal accepted(string text)
    signal edited(string text)
    // Every key, before the box uses it. The lock screen looks for Caps Lock.
    signal keyPressed(var event)

    implicitWidth: 200
    implicitHeight: Theme.control
    radius: Theme.radiusField
    color: Theme.dark ? Theme.blend(Theme.plate, Qt.rgba(0, 0, 0, 1), 0.28) : Qt.lighter(Theme.ground, 1.04)
    border.width: 1
    border.color: input.activeFocus ? (Theme.lively > 0 ? Theme.tip : Theme.inkSoft) : Theme.line
    Behavior on border.color { ColorAnimation { duration: Theme.quick } }

    function focusNow() {
        input.forceActiveFocus();
        input.selectAll();
    }

    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: Theme.s2
        anchors.rightMargin: Theme.s2
        verticalAlignment: TextInput.AlignVCenter
        color: Theme.ink
        selectionColor: Theme.tip
        selectedTextColor: Theme.tipInk
        font.family: field.mono ? Theme.mono : Theme.font
        font.pixelSize: Theme.textBody
        echoMode: field.secret ? TextInput.Password : TextInput.Normal
        selectByMouse: true
        activeFocusOnTab: true
        clip: true
        Accessible.role: Accessible.EditableText
        Accessible.name: field.label
        Keys.onPressed: event => {
            field.keyPressed(event);
            // Super and a letter is a shortcut, so don't type the letter.
            if (event.modifiers & Qt.MetaModifier)
                event.accepted = true;
        }
        onAccepted: field.accepted(text)
        onTextEdited: field.edited(text)
        Label {
            anchors.fill: parent
            visible: input.text === "" && !input.preeditText
            text: field.hint
            soft: true
        }
    }
}
