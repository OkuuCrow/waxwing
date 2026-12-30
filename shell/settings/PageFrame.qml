// The right side of the window: the page's name, "Reset this page", any
// problems with the settings file, and the page itself.

import QtQuick
import qs.tokens
import qs.parts

Item {
    id: frame
    readonly property var page: Pages.page(Pages.current)
    readonly property var changed: Pages.changedOn(page.id)
    property bool asking: false
    onPageChanged: {
        asking = false;
        scroll.contentY = 0;
    }

    Connections {
        target: Pages
        function onScrollTo(item) { frame.show(item); }
    }
    // Scrolls to an item, if it's on the page.
    function show(item) {
        for (let up = item; up; up = up.parent) {
            if (up === loader) {
                scroll.reveal(item);
                return;
            }
        }
    }

    Item {
        id: header
        x: Theme.s4 + Theme.s1
        // Long lines are hard to follow, so don't use all of a wide window.
        width: Math.min(parent.width - x * 2, Math.round(680 * Theme.scale))
        height: Theme.s3 * 2 + Theme.control
        Label {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - buttons.width - Theme.s2
            text: frame.asking ? (frame.changed.length === 1 ? qsTr("Put 1 setting back?") : qsTr("Put %1 settings back?").arg(frame.changed.length)) : frame.page.title
            heading: true
            Accessible.role: Accessible.Heading
            Accessible.name: text
        }
        Row {
            id: buttons
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: Theme.s2
            Btn {
                visible: frame.changed.length > 0 && !frame.asking
                text: qsTr("Reset this page")
                flat: true
                onClicked: {
                    frame.asking = true;
                    keep.forceActiveFocus();
                }
            }
            Btn {
                visible: frame.asking
                text: qsTr("Put back")
                danger: true
                onClicked: {
                    Pages.resetPage(frame.page.id);
                    frame.asking = false;
                }
            }
            Btn {
                id: keep
                visible: frame.asking
                text: qsTr("Keep my changes")
                onClicked: frame.asking = false
            }
        }
    }

    Notice {
        id: notice
        anchors.top: header.bottom
        x: header.x
        width: header.width
    }

    ScrollBox {
        id: scroll
        anchors { top: notice.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
        Item {
            width: scroll.width
            height: loader.height + Theme.s4 * 2
            Loader {
                id: loader
                x: header.x
                width: header.width
                visible: Daemon.ready
                source: frame.page.file || "PlainPage.qml"
            }
        }
    }
    Empty {
        visible: !Daemon.ready || !Daemon.connected
        anchors.centerIn: parent
        width: parent.width * 0.7
        text: qsTr("Waxwing's background service isn't running, so nothing can be changed. Start it with: waxwing start")
    }
}
