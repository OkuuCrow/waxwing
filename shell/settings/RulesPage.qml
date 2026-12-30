// Rules for windows, like "always open this app on workspace 2".

import QtQuick
import Quickshell
import qs.tokens
import qs.parts

Column {
    id: page
    property string problem: ""
    property bool picking: false

    Label {
        width: parent.width
        text: qsTr("A rule says how an app's windows open. It counts for new windows, and right away for opacity and screen sharing.")
        soft: true
        wrapMode: Text.WordWrap
        bottomPadding: Theme.s2
    }

    // "Make a rule for this app" on the bar opens us with the app's name.
    Component.onCompleted: {
        const app = Quickshell.env("WAXWING_RULE_APP") || "";
        if (app !== "" && !Helpers.ruleStarted) {
            Helpers.ruleStarted = true;
            list.startNew({ app: app });
        }
    }
    function pick() {
        picking = true;
        Daemon.ask("rules.pick", {}, (window, error) => {
            page.picking = false;
            page.problem = error ?? "";
            if (!window)
                return;
            if (list.editing < 0)
                list.startNew({ app: window.app });
            else
                list.draft = Object.assign({}, list.draft, { app: window.app });
        });
    }

    // "Floating, 80% see-through"
    function describe(rule) {
        const parts = [];
        for (const field of list.fields) {
            const value = rule[field.key];
            if (!value || field.key === "app" || field.key === "title")
                continue;
            if (field.type === "bool")
                parts.push(field.label);
            else if (field.key === "width" || field.key === "opacity")
                parts.push(field.label + " " + Math.round(value * 100) + "%");
            else
                parts.push(field.label + " " + value);
        }
        return parts.join(", ") || qsTr("Doesn't do anything yet");
    }
    readonly property var monitorOptions: {
        const names = Object.keys(Daemon.outputs).sort();
        return [{ value: "", label: qsTr("Any") }].concat(names.map(name => ({ value: name, label: name })));
    }

    component PickButton: Btn {
        text: page.picking ? qsTr("Click a window now") : qsTr("Choose a window")
        icon: "picker"
        enabled: !page.picking
        onClicked: page.pick()
    }
    RecordList {
        id: list
        width: parent.width
        setting: "windows.rules"
        addText: qsTr("Add a rule")
        emptyText: qsTr("No rules yet.")
        titleOf: rule => [rule.app ? (Apps.entry(rule.app)?.name ?? rule.app) : "", rule.title ? qsTr("title has \"%1\"").arg(rule.title) : ""].filter(text => text !== "").join(", ")
        detailOf: rule => page.describe(rule)
        check: rule => {
            if (!rule.app && !rule.title)
                return qsTr("Say which app or window title this is for. Without one it would hit every window.");
            // Full size means "leave it alone", so it doesn't need saving.
            if (rule.opacity >= 1)
                delete rule.opacity;
            return "";
        }
        fields: [
            { key: "app", label: qsTr("App"), type: "text", hint: qsTr("Like org.gnome.Calculator") },
            { key: "title", label: qsTr("Title has"), type: "text", help: qsTr("Leave empty for all of the app's windows.") },
            { key: "floating", label: qsTr("Floating"), type: "bool" },
            { key: "maximized", label: qsTr("Full width"), type: "bool" },
            { key: "fullscreen", label: qsTr("Fullscreen"), type: "bool" },
            { key: "no_focus", label: qsTr("Opens without taking focus"), type: "bool" },
            { key: "private", label: qsTr("Hidden from screen sharing"), type: "bool", help: qsTr("Shows up black in calls, recordings and screenshots.") },
            { key: "width", label: qsTr("Width"), type: "choice", options: [
                { value: "", label: qsTr("Normal") }, { value: 0.333, label: qsTr("A third") }, { value: 0.5, label: qsTr("Half") },
                { value: 0.667, label: qsTr("Two thirds") }, { value: 1, label: qsTr("All of it") }] },
            { key: "opacity", label: qsTr("Opacity"), type: "float", min: 0.1, max: 1, step: 0.05, normal: 1 },
            { key: "workspace", label: qsTr("Workspace"), type: "text", hint: qsTr("Like chat"), help: qsTr("Opens on the workspace with this name. It gets made if it isn't there.") },
            { key: "monitor", label: qsTr("Monitor"), type: "choice", options: page.monitorOptions }
        ]
        extra: Component {
            Column {
                spacing: Theme.s2
                PickButton {}
                RulePreview {
                    width: parent.width
                    rule: list.tidy(list.draft)
                }
            }
        }
        PickButton {}
    }
    Label {
        visible: page.problem !== ""
        width: parent.width
        text: page.problem
        color: Theme.hot
        wrapMode: Text.WordWrap
    }
}
