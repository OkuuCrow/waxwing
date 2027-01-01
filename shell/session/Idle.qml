// What happens when nobody touches the computer for a while: dim, lock,
// turn the screen off, sleep. The times are in Settings, with different
// ones for battery. 0 means never.
//
// Videos, games and calls can ask to stay awake, and we respect that.

import QtQuick
import Quickshell
import Quickshell.Services.UPower
import Quickshell.Wayland
import qs.tokens
import qs.parts

Scope {
    id: idle
    readonly property bool onBattery: UPower.onBattery
    readonly property bool allowed: Daemon.ready && !Daemon.caffeine && !resting.running

    readonly property int lockAfter: seconds("lock.minutes", "lock.battery_minutes")
    readonly property int screenOffAfter: seconds("lock.screen_off_minutes", "lock.battery_screen_off_minutes")
    readonly property int sleepAfter: seconds("lock.sleep_minutes", "lock.battery_sleep_minutes")

    function seconds(pluggedIn, battery) {
        return (Config.v[onBattery ? battery : pluggedIn] ?? 0) * 60;
    }

    // ---- Screen time shouldn't count while you're away
    IdleMonitor {
        id: away
        enabled: Config.v["screentime.on"] ?? false
        timeout: 120
        respectInhibitors: true
        onIsIdleChanged: Daemon.ask("idle", { on: isIdle })
    }

    // ---- 1. Dim, half a minute before locking
    IdleMonitor {
        id: dim
        enabled: idle.allowed && idle.lockAfter > 0 && !Daemon.locked
        timeout: Math.max(5, idle.lockAfter - 30)
        respectInhibitors: true
    }
    Variants {
        model: dim.isIdle && !Daemon.locked ? Quickshell.screens : []
        PanelWindow {
            required property var modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.namespace: "waxwing-dim"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region {}
            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(0, 0, 0, 0.6)
                opacity: 0
                Component.onCompleted: opacity = 1
                // Slow, so you have time to notice and move the mouse.
                Behavior on opacity { NumberAnimation { duration: Theme.open * 8 } }
            }
        }
    }

    // ---- 2. Lock
    IdleMonitor {
        enabled: idle.allowed && idle.lockAfter > 0
        timeout: idle.lockAfter
        respectInhibitors: true
        onIsIdleChanged: if (isIdle && !Daemon.locked) Daemon.ask("lock", {})
    }

    // ---- 3. Screen off, and on again when somebody is back
    IdleMonitor {
        enabled: idle.allowed && idle.screenOffAfter > 0
        timeout: idle.screenOffAfter
        respectInhibitors: true
        onIsIdleChanged: Daemon.niriDo(isIdle ? "PowerOffMonitors" : "PowerOnMonitors")
    }

    // ---- 4. Sleep. The daemon locks first if that's switched on.
    IdleMonitor {
        enabled: idle.allowed && idle.sleepAfter > 0
        timeout: idle.sleepAfter
        respectInhibitors: true
        onIsIdleChanged: if (isIdle) Daemon.ask("power", { what: "sleep" })
    }

    // After waking up, start counting again. Without this the computer would
    // stay on forever if something other than you woke it.
    Connections {
        target: Daemon
        function onHappened(name) {
            if (name === "woke")
                resting.start();
        }
    }
    Timer {
        id: resting
        interval: 1000
    }
}
