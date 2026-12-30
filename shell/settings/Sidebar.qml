// The search box and the list of pages. While you're searching, the results
// take the place of the list.

import QtQuick
import qs.tokens
import qs.parts

Item {
    id: sidebar
    readonly property var results: Pages.search(box.text)
    readonly property bool searching: box.text.trim() !== ""
    property int picked: 0

    function search() {
        box.focusNow();
    }
    function choose(result) {
        if (!result)
            return;
        Pages.open(result.page, result.key);
        box.text = "";
    }
    onResultsChanged: picked = 0

    Field {
        id: box
        x: Theme.s3
        y: Theme.s3
        width: parent.width - Theme.s3 * 2
        hint: qsTr("Search")
        label: qsTr("Search settings")
        onAccepted: sidebar.choose(sidebar.results[sidebar.picked])
        Keys.onDownPressed: {
            if (sidebar.searching)
                sidebar.picked = Math.min(sidebar.results.length - 1, sidebar.picked + 1);
            else
                pageList.focusCurrent();
        }
        Keys.onUpPressed: sidebar.picked = Math.max(0, sidebar.picked - 1)
        Keys.onEscapePressed: box.text = ""
        Icon {
            name: "search"
            color: Theme.inkSoft
            size: Math.round(Theme.icon * 0.85)
            visible: box.text === ""
            anchors { right: parent.right; rightMargin: Theme.s2; verticalCenter: parent.verticalCenter }
        }
    }

    ScrollBox {
        id: scroll
        anchors { top: box.bottom; topMargin: Theme.s2; left: parent.left; right: parent.right; bottom: parent.bottom }
        PageList {
            id: pageList
            visible: !sidebar.searching
            x: Theme.s1
            width: scroll.width - Theme.s1 * 2
            onShow: item => scroll.reveal(item)
        }
        Column {
            visible: sidebar.searching
            x: Theme.s1
            width: scroll.width - Theme.s1 * 2
            Repeater {
                model: sidebar.searching ? sidebar.results : []
                ListItem {
                    required property var modelData
                    required property int index
                    width: parent.width
                    title: modelData.title
                    detail: modelData.detail
                    selected: index === sidebar.picked
                    onSelectedChanged: if (selected) scroll.reveal(this)
                    onClicked: sidebar.choose(modelData)
                }
            }
            Empty {
                visible: sidebar.results.length === 0
                width: parent.width
                text: qsTr("No setting matches that.")
            }
        }
    }
}
