// Talks to greetd, which checks the password and starts your desktop.
// This file never decides if a password is right. It only passes it on.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd

Scope {
    id: login
    property string user: ""
    property var session: null          // { name, command }
    property string message: ""
    property bool problem: false
    property bool busy: false
    // What greetd wants to know now. Usually the password.
    property string question: ""
    property bool visibleAnswer: false
    property string answer: ""
    signal cleared

    function start(password) {
        if (busy || user === "" || !session)
            return;
        message = "";
        problem = false;
        busy = true;
        answer = password;
        // A second question, like a code from your phone.
        if (question !== "") {
            question = "";
            Greetd.respond(password);
            answer = "";
            return;
        }
        Greetd.createSession(user);
    }
    // Forget everything, for when you pick somebody else.
    function reset() {
        if (Greetd.state !== GreetdState.Inactive)
            Greetd.cancelSession();
        busy = false;
        question = "";
        answer = "";
        cleared();
    }

    Connections {
        target: Greetd
        function onAuthMessage(text, isError, wantsAnswer, canShow) {
            if (!wantsAnswer) {
                login.message = text;
                login.problem = isError;
                Greetd.respond("");
            } else if (login.answer !== "" && !canShow) {
                // The password was typed already, so hand it over.
                const password = login.answer;
                login.answer = "";
                Greetd.respond(password);
            } else {
                login.busy = false;
                login.question = text.replace(/:\s*$/, "");
                login.visibleAnswer = canShow;
                login.cleared();
            }
        }
        function onAuthFailure(text) {
            login.message = qsTr("That didn't work. Try again.");
            login.problem = true;
            login.reset();
        }
        function onError(text) {
            login.message = text;
            login.problem = true;
            login.reset();
        }
        function onReadyToLaunch() {
            memory.setText(JSON.stringify({ user: login.user, session: login.session.name }));
            Greetd.launch(login.session.command, ["XDG_SESSION_TYPE=wayland"], true);
        }
    }

    // ---- Who logged in last
    readonly property string folder: Quickshell.env("WAXWING_GREETER_FOLDER") || "/var/lib/waxwing-greeter"
    property var last: ({})
    FileView {
        id: memory
        path: login.folder + "/last.json"
        blockLoading: true
        blockWrites: true
        printErrors: false
        onLoaded: {
            try {
                login.last = JSON.parse(text());
            } catch (problem) {
                login.last = {};
            }
            login.pickLast();
        }
    }

    function pickLast() {
        user = people.find(one => one.user === last.user)?.user ?? people[0]?.user ?? "";
        session = sessions.find(one => one.name === last.session) ?? sessions.find(one => one.name === "Waxwing") ?? sessions[0] ?? null;
    }

    // ---- Everybody who can log in
    property var people: []
    FileView {
        path: "/etc/passwd"
        blockLoading: true
        onLoaded: {
            login.people = text().split("\n").map(line => line.split(":"))
                .filter(p => p.length > 6 && Number(p[2]) >= 1000 && Number(p[2]) < 60000 && !/(nologin|false)$/.test(p[6]))
                .map(p => ({ user: p[0], name: p[4].split(",")[0] || p[0] }));
            login.pickLast();
        }
    }

    // ---- Every desktop that's installed
    property var sessions: []
    Process {
        running: true
        command: ["sh", "-c", 'for f in /usr/share/wayland-sessions/*.desktop /usr/local/share/wayland-sessions/*.desktop; do [ -f "$f" ] && { echo "[file]"; cat "$f"; echo; }; done']
        stdout: StdioCollector {
            onStreamFinished: {
                const found = [];
                for (const file of text.split("[file]\n").slice(1)) {
                    // Only the first section counts.
                    const main = file.split(/\n\[(?!Desktop Entry)/)[0];
                    const read = key => main.match(new RegExp("^" + key + "=(.*)$", "m"))?.[1].trim() ?? "";
                    const hidden = read("Hidden") === "true" || read("NoDisplay") === "true";
                    if (read("Exec") && !hidden && !found.some(one => one.name === read("Name")))
                        found.push({ name: read("Name"), command: read("Exec").split(/\s+/) });
                }
                login.sessions = found;
                login.pickLast();
            }
        }
    }
}
