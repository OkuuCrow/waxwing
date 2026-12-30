// The buttons an app gave its notification, and a box to reply in.

import QtQuick
import qs.tokens
import qs.parts

Column {
    id: root
    property var entry: ({})
    readonly property var real: NotificationStore.live[entry.key] ?? null
    readonly property var actions: (real?.actions ?? []).filter(action => action.identifier !== "default" && action.text !== "")
    readonly property bool canReply: real?.hasInlineReply ?? false
    readonly property bool empty: actions.length === 0 && !canReply && (entry.buttons ?? []).length === 0
    property bool replying: false
    signal used

    visible: !empty
    spacing: Theme.s2

    function send(text) {
        if (text.trim() === "")
            return;
        // The app may close it right away, so keep the key first.
        const key = entry.key;
        real.sendInlineReply(text);
        NotificationStore.change(key, () => ({ seen: true }));
        replying = false;
        used();
    }

    Flow {
        visible: !root.replying
        width: parent.width
        spacing: Theme.s1
        Btn {
            visible: root.canReply
            text: root.real?.inlineReplyPlaceholder || qsTr("Reply")
            onClicked: {
                root.replying = true;
                reply.focusNow();
            }
        }
        Repeater {
            model: root.actions
            Btn {
                required property var modelData
                text: modelData.text
                width: Math.min(implicitWidth, root.width)
                onClicked: {
                    NotificationStore.change(root.entry.key, () => ({ seen: true }));
                    modelData.invoke();
                    root.used();
                }
            }
        }
        Repeater {
            model: root.entry.buttons ?? []
            Btn {
                required property var modelData
                text: modelData.text
                onClicked: {
                    modelData.run();
                    root.used();
                }
            }
        }
    }
    Row {
        visible: root.replying
        width: parent.width
        spacing: Theme.s1
        Field {
            id: reply
            width: parent.width - sendButton.width - parent.spacing
            hint: qsTr("Reply to %1").arg(root.entry.title ?? "")
            onAccepted: text => root.send(text)
            Keys.onEscapePressed: {
                root.replying = false;
                text = "";
            }
        }
        Btn {
            id: sendButton
            text: qsTr("Send")
            onClicked: root.send(reply.text)
        }
    }
}
