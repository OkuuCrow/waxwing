// Pick a theme you have, open a file, or get one from the KDE Store. The
// Cursors and App icons pages both use this. Nothing goes online before you
// search.

import QtQuick
import qs.tokens
import qs.parts

Column {
    id: page
    property string kind: "cursors"    // or "icons"
    readonly property bool icons: kind === "icons"
    readonly property string setting: icons ? "look.icon_theme" : "look.cursor_theme"
    property var keys: []              // settings to show under the themes
    property var mine: []
    property string problem: ""

    // The store
    property var found: null
    property string storeProblem: ""
    property string words: ""          // what the results are for
    property string sort: "popular"
    property int shelf: 0              // which page of results
    property bool more: false
    property bool looking: false
    property var opened: null          // the one you clicked
    property bool fetching: false
    property string news: ""

    readonly property int columns: Math.max(2, Math.floor(width / (200 * Theme.scale)))
    readonly property int cell: Math.floor((width - (columns - 1) * Theme.s3) / columns)

    Component.onCompleted: refresh()
    function refresh() {
        Daemon.ask(page.kind + ".list", {}, (answer, error) => {
            problem = error ?? "";
            mine = answer ?? [];
        });
    }
    function search(next) {
        if (looking)
            return;
        looking = true;
        storeProblem = "";
        const wanted = next ? shelf + 1 : 0;
        if (!next) {
            words = box.text;
            opened = null;
        }
        Daemon.ask(page.kind + ".search", { text: words, sort: sort, page: wanted }, (answer, error) => {
            looking = false;
            storeProblem = error ?? "";
            if (error)
                return;
            shelf = wanted;
            // The store gives us ten at a time.
            more = answer.length === 10;
            // Skip ones we have, the list can move between two pages.
            const old = next ? found : [];
            found = old.concat(answer.filter(one => !old.some(other => other.id === one.id)));
        });
    }
    function get(item, file) {
        fetching = true;
        news = "";
        storeProblem = "";
        Daemon.ask(page.kind + ".install", { id: item.id, file: file }, (answer, error) => {
            fetching = false;
            storeProblem = error ?? "";
            if (error)
                return;
            news = qsTr("You're using %1 now.").arg(answer.names[0]);
            refresh();
        });
    }

    component Strip: Image {
        anchors.centerIn: parent
        width: Math.min(parent.width - 8, 192 * Theme.scale)
        fillMode: Image.PreserveAspectFit
        mipmap: true
    }
    component Words: Label {
        visible: text !== ""
        width: page.width
        topPadding: Theme.s1
        wrapMode: Text.WordWrap
    }

    // ---- The ones you have
    Grid {
        width: parent.width
        columns: page.columns
        spacing: Theme.s3
        Repeater {
            model: page.mine
            Tile {
                id: tile
                required property var modelData
                width: page.cell
                shape: 0.36
                title: modelData.name
                chosen: Config.v[page.setting] === modelData.id
                onClicked: Daemon.ask("set", { key: page.setting, value: modelData.id }, (answer, error) => page.problem = error ?? "")
                Strip { visible: !page.icons; source: page.icons ? "" : Apps.fileUrl(tile.modelData.preview) }
                Row {
                    anchors.centerIn: parent
                    spacing: Math.round(5 * Theme.scale)
                    Repeater {
                        model: tile.modelData.icons ?? []
                        Image {
                            required property string modelData
                            width: Math.round(24 * Theme.scale)
                            height: width
                            sourceSize: Qt.size(48, 48)
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                            source: Apps.fileUrl(modelData)
                        }
                    }
                }
                IconButton {
                    visible: tile.modelData.mine
                    anchors { top: parent.top; right: parent.right }
                    icon: "trash"
                    label: qsTr("Delete %1").arg(tile.modelData.name)
                    onClicked: Daemon.ask(page.kind + ".remove", { id: tile.modelData.id }, (answer, error) => {
                        page.problem = error ?? "";
                        page.refresh();
                    })
                }
            }
        }
    }
    Words { text: page.problem; color: Theme.hot }
    Item { width: 1; height: Theme.s2 }
    Btn {
        visible: page.icons && Config.v[page.setting] !== ""
        flat: true
        icon: "undo"
        text: qsTr("Go back to the system's icons")
        onClicked: Daemon.ask("reset", { key: page.setting })
    }
    SettingLines { width: parent.width; keys: page.keys }

    // ---- The KDE Store
    Section {
        width: parent.width
        title: qsTr("KDE Store")
        help: (page.icons ? qsTr("Look for icons other people made.") : qsTr("Look for cursors other people made.")) + " " + qsTr("Nothing goes online until you press Find. You can also paste a link from store.kde.org.")
    }
    Row {
        width: parent.width
        spacing: Theme.s2
        Field {
            id: box
            width: Math.min(parent.width - go.width - Theme.s2, Math.round(340 * Theme.scale))
            hint: page.icons ? qsTr("Like Tela. Empty shows everything.") : qsTr("Like Bibata. Empty shows everything.")
            label: page.icons ? qsTr("Find icons") : qsTr("Find cursors")
            onAccepted: page.search(false)
        }
        Btn { id: go; text: page.looking ? qsTr("Looking...") : qsTr("Find"); enabled: !page.looking; onClicked: page.search(false) }
    }
    Item { width: 1; height: Theme.s1 }
    Choice {
        label: qsTr("Show first")
        current: page.sort
        options: [{ value: "popular", label: qsTr("Most downloaded") }, { value: "new", label: qsTr("Newest") }, { value: "best", label: qsTr("Best rated") }]
        onPicked: value => {
            page.sort = value;
            if (page.found !== null)
                page.search(false);
        }
    }
    Words { text: page.opened ? "" : page.storeProblem; color: Theme.hot }
    Words { text: page.found !== null && page.found.length === 0 && !page.looking ? qsTr("Nothing with that name.") : ""; soft: true }
    Item { width: 1; height: Theme.s2 }
    Grid {
        width: parent.width
        columns: page.columns
        spacing: Theme.s3
        Repeater {
            model: page.found ?? []
            Tile {
                id: offer
                required property var modelData
                width: page.cell
                title: modelData.name
                detail: qsTr("%1, %2 downloads").arg(modelData.by).arg(Number(modelData.downloads).toLocaleString(Qt.locale(), "f", 0))
                chosen: page.opened?.id === modelData.id
                onClicked: {
                    page.opened = modelData;
                    page.news = "";
                    page.storeProblem = "";
                    Qt.callLater(() => Pages.scrollTo(choose));
                }
                Image {
                    id: picture
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.width: 400
                    Component.onCompleted: if (offer.modelData.picture)
                        Daemon.ask("store.picture", { address: offer.modelData.picture }, answer => source = answer ? "file://" + answer : "")
                }
                Icon { visible: picture.status !== Image.Ready; anchors.centerIn: parent; name: page.icons ? "apps" : "cursor"; color: Theme.inkSoft }
            }
        }
    }
    Btn {
        visible: page.found !== null && page.more
        text: page.looking ? qsTr("Looking...") : qsTr("Show more")
        enabled: !page.looking
        onClicked: page.search(true)
    }

    // ---- Which file? Many have one for each colour.
    Column {
        id: choose
        visible: page.opened !== null
        width: parent.width
        Section {
            width: parent.width
            title: page.opened?.name ?? ""
            help: {
                const count = page.opened?.files.length ?? 0;
                if (page.fetching)
                    return page.icons ? qsTr("Downloading. Big themes can take a few minutes.") : qsTr("Downloading. This can take a moment.");
                if (page.news !== "")
                    return page.news;
                return count === 0 ? qsTr("There's no file here that works on Linux. Its page in the store might say more.") : count === 1 ? qsTr("Click to download it and use it.") : qsTr("Pick one to download and use.");
            }
        }
        Words { text: page.storeProblem; color: Theme.hot }
        Repeater {
            model: page.opened?.files ?? []
            ListItem {
                required property var modelData
                x: -Theme.s2
                width: page.width + Theme.s2 * 2
                title: modelData.name
                detail: modelData.size > 1024 ? qsTr("%1 MB").arg((modelData.size / 1024).toFixed(1)) : qsTr("%1 KB").arg(modelData.size)
                icon: "download"
                clickable: !page.fetching
                onClicked: if (!page.fetching) page.get(page.opened, modelData.number)
            }
        }
        Btn { flat: true; icon: "globe"; text: qsTr("Open its page in the store"); onClicked: Qt.openUrlExternally(page.opened.page) }
    }

    // ---- A file
    Section {
        width: parent.width
        title: qsTr("From a file")
        help: page.icons ? qsTr("An icon theme you downloaded: a .tar.gz, .tar.xz or .zip file. Waxwing only takes the pictures out of it and never runs anything.") : qsTr("A cursor theme you downloaded: a .tar.gz, .tar.xz or .zip file. Waxwing only takes the cursors out of it and never runs anything.")
    }
    Row {
        width: parent.width
        spacing: Theme.s2
        Field {
            id: path
            width: Math.min(parent.width - use.width - Theme.s2, Math.round(420 * Theme.scale))
            text: "~/Downloads/"
            label: qsTr("File to import")
            onAccepted: use.clicked()
        }
        Btn {
            id: use
            text: page.fetching ? qsTr("Working...") : qsTr("Import")
            enabled: !page.fetching
            onClicked: { page.fetching = true; Daemon.ask(page.kind + ".import", { path: path.text }, (answer, error) => {
                page.fetching = false;
                fileNews.bad = !!error;
                fileNews.text = error ?? qsTr("You're using %1 now.").arg(answer.names[0]);
                page.refresh();
            }); }
        }
    }
    Words { id: fileNews; property bool bad: false; color: bad ? Theme.hot : Theme.inkSoft }
}
