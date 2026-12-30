// Script widgets, commands that run when something happens, web searches,
// and single design numbers.

import QtQuick
import qs.tokens
import qs.parts

Column {
    id: page

    SettingLines {
        width: parent.width
        page: "Advanced"
    }

    Section {
        width: parent.width
        topPadding: 0
        setting: "widgets.script"
        title: qsTr("Script widgets")
        help: qsTr("Shows what a program prints on the bar. Scripts made for Waybar work too. After adding one here, put it on the bar from the Bar page.")
    }
    RecordList {
        width: parent.width
        setting: "widgets.script"
        addText: qsTr("Add a script widget")
        detailOf: one => one.run ?? ""
        blank: ({ every: 60 })
        fields: [
            { key: "name", label: qsTr("Name"), type: "text", hint: qsTr("Like mail") },
            { key: "run", label: qsTr("Command"), type: "text", mono: true, hint: qsTr("Like ~/bin/mail.sh") },
            { key: "every", label: qsTr("Run again after"), help: qsTr("Seconds. 0 is only once, for scripts that keep running."), type: "int", min: 0, max: 3600, step: 10 },
            { key: "click", label: qsTr("When you click it"), type: "text", mono: true, hint: qsTr("Another command") },
            { key: "right_click", label: qsTr("When you right-click it"), type: "text", mono: true }
        ]
        check: one => {
            if (!one.name || !one.run)
                return qsTr("It needs a name and a command.");
            if (records.some((other, i) => i !== editing && other.name === one.name))
                return qsTr("There's already one called %1.").arg(one.name);
            return "";
        }
    }

    Section {
        width: parent.width
        setting: "hooks"
        title: qsTr("Run a command when something happens")
    }
    RecordList {
        id: hooks
        readonly property var events: [
            { value: "wallpaper", label: qsTr("The wallpaper changes") }, { value: "palette", label: qsTr("The colours change") },
            { value: "lock", label: qsTr("The screen locks") }, { value: "unlock", label: qsTr("The screen unlocks") },
            { value: "monitors", label: qsTr("A monitor comes or goes") }, { value: "workspace", label: qsTr("You switch workspace") }
        ]
        width: parent.width
        setting: "hooks"
        addText: qsTr("Add a command")
        blank: ({ on: "wallpaper" })
        titleOf: one => events.find(event => event.value === one.on)?.label ?? one.on ?? ""
        detailOf: one => one.run ?? ""
        fields: [
            { key: "on", label: qsTr("When"), type: "choice", options: hooks.events },
            { key: "run", label: qsTr("Command"), type: "text", mono: true, hint: qsTr("Like ~/bin/lights.sh") }
        ]
        check: one => one.run ? "" : qsTr("Say which command to run.")
    }

    Section {
        width: parent.width
        setting: "launcher.web"
        title: qsTr("Web searches")
        help: qsTr("In the launcher, type the letters, a space, and what you're looking for.")
    }
    RecordList {
        width: parent.width
        setting: "launcher.web"
        addText: qsTr("Add a web search")
        titleOf: one => qsTr("%1   %2").arg(one.key ?? "").arg(one.name ?? "")
        detailOf: one => one.url ?? ""
        fields: [
            { key: "key", label: qsTr("Letters"), type: "text", hint: qsTr("Like w") },
            { key: "name", label: qsTr("Name"), type: "text", hint: qsTr("Like Wikipedia") },
            { key: "url", label: qsTr("Address"), type: "text", help: qsTr("%s is where your words go."), hint: "https://example.com/?q=%s" }
        ]
        check: one => {
            if (!one.key || !one.name)
                return qsTr("It needs letters and a name.");
            if (/\s/.test(one.key))
                return qsTr("The letters can't have a space in them.");
            if (!/^https?:\/\//.test(one.url ?? "") || !one.url.includes("%s"))
                return qsTr("The address has to start with https:// and have %s in it.");
            if (records.some((other, i) => i !== editing && other.key === one.key))
                return qsTr("Another search already uses those letters.");
            return "";
        }
    }

    Section {
        width: parent.width
        setting: "tokens"
        title: qsTr("Sizes and corners")
        help: qsTr("The numbers the whole shell is drawn with. Empty means the normal one.")
    }
    TokenLines { width: parent.width }

    Section {
        width: parent.width
        title: qsTr("The settings file")
        help: qsTr("Everything here is saved in one text file. You can change that too, and it's used as soon as you save it.")
    }
    Btn {
        text: qsTr("Open waxwing.toml")
        icon: "file"
        onClicked: Daemon.ask("open", { path: Helpers.config + "/waxwing.toml" })
    }
}
