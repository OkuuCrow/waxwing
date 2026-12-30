// Checks your password with PAM, the part of Linux that knows passwords.
// letIn is sent from one place only, and only when PAM answers Success.
// Everything else (errors, crashes, missing files) keeps the screen locked.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import qs.parts

Scope {
    id: auth

    signal letIn
    property bool done: false

    // What's typed right now. Here, so every monitor shows the same thing.
    property string typed: ""
    // What PAM gets when it asks for the password.
    property string sending: ""
    property bool sent: false

    property int tries: 0
    property string message: ""        // our own words
    property string pamText: ""        // what PAM wants to tell you
    property bool pamTextIsError: false
    property string question: ""       // PAM wants something else, like a code
    property bool questionVisible: false
    readonly property bool checking: password.active && question === ""

    // ---- Which PAM file to use
    // An empty file counts as missing.
    readonly property string service: ourFile.text() !== "" ? "waxwing" : loginFile.text() !== "" ? "login" : ""
    PamFile { id: ourFile; path: "/etc/pam.d/waxwing" }
    PamFile { id: loginFile; path: "/etc/pam.d/login" }
    PamFile { id: fingerprintFile; path: "/etc/pam.d/waxwing-fingerprint" }
    component PamFile: FileView {
        blockLoading: true
        printErrors: false
    }

    // Enter was pressed.
    function submit() {
        if (done || checking)
            return;
        if (question !== "") {
            const answer = typed;
            typed = "";
            question = "";
            password.respond(answer);
            return;
        }
        // Look again, in case somebody fixed or removed the file.
        ourFile.reload();
        loginFile.reload();
        message = "";
        pamText = "";
        sending = typed;
        sent = false;
        typed = "";
        password.config = service;
        if (service === "" || !password.start())
            message = cantCheck();
    }

    function cantCheck() {
        return qsTr("Your password couldn't be checked. The problem is in /etc/pam.d/%1. You can fix it from a text console, with Ctrl+Alt+F3.").arg(service || "waxwing");
    }

    // The only way in.
    function finish(result) {
        if (result !== PamResult.Success || done)
            return;
        done = true;
        password.abort();
        fingerprint.abort();
        letIn();
    }

    PamContext {
        id: password
        onPamMessage: {
            if (!responseRequired) {
                auth.pamText = message;
                auth.pamTextIsError = messageIsError;
            } else if (auth.sent || responseVisible) {
                // PAM wants something else too, like a code from your phone.
                // A visible answer is never the password, so don't send that.
                auth.question = message;
                auth.questionVisible = responseVisible;
            } else if (auth.sending !== "") {
                const answer = auth.sending;
                auth.sending = "";
                auth.sent = true;
                respond(answer);
            } else {
                // Nothing was typed. Don't count that as a wrong password.
                abort();
                auth.message = qsTr("Type your password.");
            }
        }
        onCompleted: result => {
            auth.sending = "";
            auth.question = "";
            if (!auth.pamTextIsError)
                auth.pamText = "";
            if (result === PamResult.Success) {
                auth.finish(result);
            } else if (result === PamResult.Error) {
                auth.message = auth.cantCheck();
            } else {
                auth.tries += 1;
                auth.message = auth.tries === 1 ? qsTr("That wasn't it.") : qsTr("That wasn't it. %1 tries so far.").arg(auth.tries);
            }
        }
    }

    // ---- Fingerprint, at the same time as the password
    readonly property bool wantsFingerprint: (Config.v["lock.fingerprint"] ?? false) && fingerprintFile.text() !== ""
    property bool covered: false
    property int quickFails: 0
    property double startedAt: 0
    property string fingerprintText: ""
    onWantsFingerprintChanged: if (covered) startFingerprint()

    function startFingerprint() {
        covered = true;
        if (!wantsFingerprint || done || quickFails >= 5)
            return;
        startedAt = Date.now();
        fingerprint.start();
    }
    PamContext {
        id: fingerprint
        config: "waxwing-fingerprint"
        onPamMessage: {
            // This file should only look at fingers. Never answer it.
            if (responseRequired)
                abort();
            else
                auth.fingerprintText = message;
        }
        onCompleted: result => {
            auth.fingerprintText = "";
            if (result === PamResult.Success) {
                auth.finish(result);
                return;
            }
            // The reader gives up by itself after a while, so start it again.
            // If it fails right away there probably isn't one.
            auth.quickFails = Date.now() - auth.startedAt < 4000 ? auth.quickFails + 1 : 0;
            again.start();
        }
    }
    Timer {
        id: again
        interval: 800
        onTriggered: auth.startFingerprint()
    }
    Connections {
        target: Daemon
        // Readers often need a new start after sleeping.
        function onHappened(name) {
            if (name === "woke" && auth.covered) {
                fingerprint.abort();
                auth.quickFails = 0;
                again.start();
            }
        }
    }
}
