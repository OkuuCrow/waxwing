// The window of the first setup: one step at a time, with buttons below.

import QtQuick
import qs.tokens
import qs.parts
import qs.session

Dialog {
    id: dialog
    title: qsTr("Setup")
    boxWidth: Math.round(600 * Theme.scale)
    dim: false              // so you can see what your choices do
    needsKeyboard: false    // and keep using everything else

    readonly property var steps: [
        { file: "StepLook.qml", title: qsTr("Pick a picture"), about: qsTr("The colours come from it.") },
        { file: "StepMood.qml", title: qsTr("How should it feel?"), about: qsTr("Point at one to see it move. You can change every part of it later.") },
        { file: "StepLayout.qml", title: qsTr("Set up the bar"), about: qsTr("There's a lot more of this in Settings.") },
        { file: "StepPins.qml", title: qsTr("Pin some apps"), about: qsTr("Pinned apps are always on the bar.") },
        { file: "StepKeys.qml", title: qsTr("Ten shortcuts worth knowing"), about: "" }
    ]
    property int step: 0
    readonly property bool last: step === steps.length - 1
    signal finished

    onDismissed: finished()
    onShownChanged: if (shown) next.forceActiveFocus()

    Column {
        width: parent.width
        spacing: Theme.s1

        Item {
            width: parent.width
            height: Math.max(heading.height, bird.height)
            Waxwing { id: bird; size: Math.round(66 * Theme.scale) }
            Label {
                id: heading
                anchors { left: bird.right; leftMargin: Theme.s2; verticalCenter: parent.verticalCenter }
                text: dialog.steps[dialog.step].title
                heading: true
            }
            Label {
                anchors.right: parent.right
                anchors.baseline: heading.baseline
                text: qsTr("%1 of %2").arg(dialog.step + 1).arg(dialog.steps.length)
                soft: true
            }
        }
        Label {
            width: parent.width
            // Keeps its space when it's empty, so the steps line up.
            text: dialog.steps[dialog.step].about || " "
            soft: true
            wrapMode: Text.WordWrap
        }
        Item { width: 1; height: Theme.s2 }

        // The same height for every step, so the buttons stay put.
        Loader {
            width: parent.width
            height: Math.min(Math.round(330 * Theme.scale), dialog.room - bird.height - Theme.control * 3)
            source: dialog.steps[dialog.step].file
        }
        Item { width: 1; height: Theme.s3 }

        Item {
            width: parent.width
            height: Theme.control
            Btn {
                visible: !dialog.last
                x: -Theme.s3        // so the word lines up with the rest
                text: qsTr("Skip setup")
                flat: true
                onClicked: dialog.finished()
            }
            Row {
                anchors.right: parent.right
                spacing: Theme.s2
                Btn {
                    visible: dialog.step > 0
                    text: qsTr("Back")
                    flat: true
                    onClicked: dialog.step -= 1
                }
                Btn {
                    id: next
                    text: dialog.last ? qsTr("Done") : qsTr("Next")
                    primary: true
                    onClicked: dialog.last ? dialog.finished() : dialog.step += 1
                }
            }
        }
    }
}
