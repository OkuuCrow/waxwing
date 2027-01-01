pragma Singleton

// How loud each part of the music is right now, for the dancing bars. cava
// does the listening. It only runs while something plays and somebody is
// showing the bars.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.UPower

Singleton {
    id: music
    property int watchers: 0
    property var bars: []
    property bool missing: false
    readonly property int count: 64
    readonly property bool playing: Mpris.players.values.some(one => one.isPlaying)
    readonly property bool allowed: !Daemon.gameMode && !Daemon.locked && (!UPower.onBattery || (Config.v["music.battery"] ?? false))
    readonly property bool wanted: watchers > 0 && playing && allowed && !missing

    // Gives this many bars, from low to high notes. Each one is 0 to 1.
    function take(many) {
        const list = [];
        const wild = Config.v["music.gain"] ?? 1;
        for (let i = 0; i < many; i++) {
            const from = Math.floor(i * bars.length / many);
            const to = Math.max(from + 1, Math.floor((i + 1) * bars.length / many));
            let most = 0;
            for (let j = from; j < to; j++)
                most = Math.max(most, bars[j] ?? 0);
            list.push(Math.min(1, most / 100 * wild));
        }
        return list;
    }

    Process {
        running: music.wanted
        // cava reads its settings from this small file that we write for it.
        command: ["sh", "-c", 'command -v cava >/dev/null || exit 9; f="$XDG_RUNTIME_DIR/waxwing/cava"; printf "%s\\n" "$1" > "$f" && exec cava -p "$f"', "sh",
            "[general]\nframerate = 25\nbars = " + music.count + "\nautosens = 1\n[output]\nmethod = raw\nraw_target = /dev/stdout\ndata_format = ascii\nascii_max_range = 100\nbar_delimiter = 59\nframe_delimiter = 10\nchannels = mono\n[smoothing]\nnoise_reduction = 70"]
        stdout: SplitParser {
            onRead: line => music.bars = line.split(";").slice(0, music.count).map(Number)
        }
        onExited: code => {
            music.missing = code === 9;
            music.bars = [];
        }
    }
}
