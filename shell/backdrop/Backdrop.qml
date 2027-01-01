// The wallpaper. When the picture changes, the new one runs, spreads or
// blows over the old one. It can also drift a little when you move between
// workspaces, and have weather in front of it.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.tokens
import qs.parts

Variants {
    model: Daemon.ready && (Config.v["wallpaper.program"] ?? "waxwing") === "waxwing" ? Quickshell.screens : []

    PanelWindow {
        id: window
        required property var modelData
        screen: modelData
        color: Theme.ground
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "waxwing-wallpaper"
        WlrLayershell.layer: WlrLayer.Background
        mask: Region {}

        readonly property string path: (Config.v["wallpaper.monitors"] ?? {})[modelData.name] || Daemon.wallpaper.path || ""
        onPathChanged: change()
        Component.onCompleted: change()

        // ---- Two pictures: the one you see and the one that's coming
        property bool second: false
        readonly property var now: second ? two : one
        readonly property var next: second ? one : two
        property bool changing: false

        function url(path) {
            return path ? "file://" + path.split("/").map(encodeURIComponent).join("/") : "";
        }
        function change() {
            if (path === "")
                return;
            // The first picture is there right away.
            if (now.source == "") {
                now.source = url(path);
                return;
            }
            if (now.source == url(path) && !changing)
                return;
            finish();
            next.source = url(path);
            if (next.status === Image.Ready)
                begin();
        }
        function begin() {
            const how = Config.v["wallpaper.transition"] ?? "random";
            if (how === "none" || Theme.motion === "off") {
                changing = true;
                finish();
                return;
            }
            const names = ["fade", "wax", "circle", "wave", "wipe", "blinds", "tiles"];
            mixer.kind = how === "random" ? 1 + Math.floor(Math.random() * 6) : Theme.motion === "reduced" ? 0 : Math.max(0, names.indexOf(how));
            mixer.seed = Math.random();
            mixer.start = Qt.point(0.15 + Math.random() * 0.7, 0.15 + Math.random() * 0.7);
            changing = true;
            run.restart();
        }
        // Swaps them, and lets go of the old picture's memory.
        function finish() {
            if (!changing)
                return;
            run.stop();
            changing = false;
            second = !second;
            mixer.t = 0;
            next.source = "";
        }

        // True when windows fill the workspace. Then nobody sees the weather,
        // so it can stop.
        readonly property bool covered: {
            const wide = Daemon.outputs[modelData.name]?.logical?.width ?? 0;
            const columns = {};
            for (const w of stage.windows)
                columns[w.layout?.pos_in_scrolling_layout?.[0] ?? w.id] = w.layout?.tile_size?.[0] ?? 0;
            const all = Object.values(columns).reduce((sum, one) => sum + one, 0);
            return wide > 0 && all >= wide * 0.93 && !Daemon.niri.overview;
        }

        Item {
            id: stage
            readonly property real drift: Theme.motion === "off" ? 0 : Config.v["wallpaper.drift"] ?? 0
            width: parent.width * (1 + drift)
            height: parent.height * (1 + drift)

            // Up and down with the workspace, sideways with the window.
            readonly property var spaces: Daemon.workspaces.filter(w => w.output === window.modelData.name)
            readonly property int place: Math.max(0, spaces.findIndex(w => w.is_active))
            readonly property var windows: Daemon.windows.filter(w => w.workspace_id === spaces[place]?.id && !w.is_floating)
            readonly property int columns: windows.reduce((most, w) => Math.max(most, w.layout?.pos_in_scrolling_layout?.[0] ?? 1), 1)
            readonly property int column: windows.find(w => w.id === spaces[place]?.active_window_id)?.layout?.pos_in_scrolling_layout?.[0] ?? 1
            y: -(height - window.height) * (spaces.length > 1 ? place / (spaces.length - 1) : 0.5)
            x: -(width - window.width) * (columns > 1 ? (column - 1) / (columns - 1) : 0.5)
            Behavior on x { NumberAnimation { duration: Theme.ms(650); easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: Theme.ms(650); easing.type: Easing.OutCubic } }

            component Picture: Image {
                anchors.fill: parent
                asynchronous: true
                cache: false
                sourceSize: fillMode === Image.Tile || fillMode === Image.Pad ? undefined : Qt.size(stage.width * Screen.devicePixelRatio, stage.height * Screen.devicePixelRatio)
                fillMode: ({ fit: Image.PreserveAspectFit, center: Image.Pad, tile: Image.Tile, stretch: Image.Stretch })[Config.v["wallpaper.fill"]] ?? Image.PreserveAspectCrop
                // The shader needs to read them, but only during a change.
                layer.enabled: window.changing
                onStatusChanged: {
                    if (this === window.next && status === Image.Ready)
                        window.begin();
                    if (status === Image.Error)
                        console.warn("Can't open the wallpaper", source);
                }
            }
            Picture { id: one; visible: !window.second && !window.changing }
            Picture { id: two; visible: window.second && !window.changing }

            Loader {
                anchors.fill: parent
                active: window.changing
                sourceComponent: ShaderEffect {
                    readonly property real t: mixer.t
                    readonly property real kind: mixer.kind
                    readonly property real seed: mixer.seed
                    readonly property point start: mixer.start
                    readonly property color waxColour: Theme.tip
                    readonly property size size: Qt.size(width, height)
                    readonly property var before: window.now
                    readonly property var after: window.next
                    fragmentShader: "file://" + Quickshell.shellPath("../assets/shaders/change.qsb")
                }
            }
        }
        QtObject {
            id: mixer
            property real t: 0
            property real kind: 0
            property real seed: 0
            property point start: Qt.point(0.5, 0.5)
        }
        NumberAnimation {
            id: run
            target: mixer
            property: "t"
            from: 0
            to: 1
            duration: Theme.ms(Config.v["wallpaper.transition_ms"] ?? 1100)
            easing.type: Easing.InOutQuad
            onFinished: window.finish()
        }

        Rectangle {
            anchors.fill: parent
            color: "black"
            opacity: Config.v["wallpaper.dim"] ?? 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: Theme.open } }
        }
        Weather {
            anchors.fill: parent
            wanted: !window.covered
        }
    }
}
