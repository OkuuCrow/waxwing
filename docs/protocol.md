# How the pieces talk

`waxwingd` listens on a Unix socket at `$XDG_RUNTIME_DIR/waxwing/waxwingd.sock`.
Every message is one line of JSON. The shell, the lock screen, the Settings app
and the `waxwing` command all use it.

## Asking for something

```
-> {"id": 7, "cmd": "set", "args": {"key": "bar.height", "value": 40}}
<- {"id": 7, "ok": true, "data": null}
<- {"id": 7, "ok": false, "error": "bar.height should be from 26 to 64."}
```

`error` is always written for a person to read, so you can show it as it is.

## Listening

Send `{"id": 1, "cmd": "listen"}` once. You get everything known so far, then
`{"event": "ready"}`, then every change as it happens. Never poll.

```
<- {"topic": "palette", "data": {...}}     a saved value that changed
<- {"event": "shell", "data": {...}}        something that happened once
```

## Topics

| Topic | What's in it |
|---|---|
| `hello` | `{protocol, version, niri: [26,12], share}` |
| `config` | every setting by full name, like `{"bar.height": 34}` |
| `config_info` | `{changed: [names], problems: [text]}` |
| `palette` | `mode ground raised line ink ink_soft tip on_tip tail good warn hot terminal[16] swatches[5]`, all hex |
| `wallpaper` | `{path, name}` |
| `niri` | `{running, workspaces[], windows[], casts[], overview, layouts, config_failed}`, items exactly as niri sends them |
| `outputs` | niri's outputs: `{"DP-1": {make, model, modes[], current_mode, logical{x,y,width,height,scale,transform}, vrr_supported, vrr_enabled}}` |
| `sensors` | `{cpu{name,use,cores[],temp}, ram{total,used,use,swap_total,swap_used,zram,temp}, gpus[{name,model,use,temp,memory_used,memory_total,watts,asleep,your_apps_only,shares_cpu_sensor,note}], net{down,up}, disk[{place,total,used}]}`. While somebody has `sensors.watch` on, also `disk_activity{read,write} fans[{name,rpm}] pressure{cpu,memory,disk} power_watts load uptime top[{pid,name,cpu,memory}]`. Missing readings are null or absent. Temperatures are Celsius, sizes are bytes. |
| `clipboard` | list of `{id, kind: text or image, what: text/link/colour/file, text, path, time, size, pinned}`, newest first |
| `clipboard_private` | true while nothing is being remembered |
| `brightness` | `{value: 0..1, name}` or null when there's no built-in screen |
| `caffeine` | true while the computer is kept awake |
| `nightlight` | true while the screen is warm |
| `timer` | `{kind: "focus" or "timer", ends: unix seconds, length: seconds, label}` or null |
| `scratchpad` | list of window ids in the scratchpad |
| `power_profiles` | true when a power profile service is there |
| `reminders` | not saved as a topic, see events |

## Events

| Event | Data |
|---|---|
| `shell` | `{action, args[]}`: something the shell should do. Actions: `panel` (`["toggle", name]`, also `open`, `close`), `launcher` (`["toggle"]`, `["clipboard"]`, `["emoji"]`), `osd` (`["volume"]`, `["mic"]`, `["brightness"]`), `keys`, `power`, `pin` (`["3"]`), `dnd`, `edit-bar`, `firstrun`, `media` (`["play-pause"]`, `["next"]`, `["previous"]`) |
| `screenshot` | `{path}` after niri saves one |
| `reminder` | an event from the calendar that starts soon |
| `timer_done` | the timer that finished |
| `undo_outputs` | `{seconds}`: monitors changed, confirm or they go back |
| `error` | `{text}`: something went wrong that nobody asked for |

Panel names: `calendar system quick notifications wallpaper tray media`.

## Commands

| Command | Arguments | Answer |
|---|---|---|
| `listen` | | |
| `get` | `{key}` or nothing for all | the value |
| `set` | `{key, value}` | |
| `reset` | `{key}` | |
| `schema` | | the list from data/settings.json |
| `shell` | `{action, args}` | passes it on as an event |
| `palettes` | | the ready-made palettes |
| `colour.pick` | | waits for a click on the screen, copies the hex code, answers with it |
| `colour.from` | `{hex}` | sets source to picked and uses it |
| `apps.list` | | `[{id, name, note, on, can_connect, connected}]` |
| `apps.connect` | `{id}` | text to show |
| `wallpaper.list` | | `[{path, name, by, licence}]` |
| `wallpaper.preview` | `{path}` | path of a small jpg |
| `wallpaper.set` | `{path, monitor?}` | |
| `wallpaper.next` | | |
| `search` | `{text}` | `[{kind: answer/file/emoji/ssh/setting, ...}]`: answer `{text, from}`, file `{name, place, path, folder}`, emoji `{text, name}`, ssh `{name}`, setting `{key, name, page}` |
| `emoji` | `{text}` | emoji only |
| `usage` | | `{appid: score}` for ranking |
| `usage.add` | `{id}` | |
| `usage.clear` | | |
| `clipboard.copy` | `{id}` | |
| `clipboard.pin` | `{id, pinned}` | |
| `clipboard.delete` | `{id}` | |
| `clipboard.clear` | | |
| `clipboard.private` | `{on}` | |
| `copy` | `{text}` | puts text on the clipboard |
| `calendar.events` | `{from: "2026-12-01", to: "2026-12-31"}` | `[{title, place, notes, start: "2026-12-30T14:00", end, all_day, calendar, file, read_only, repeats}]` |
| `calendar.understand` | `{text, day?}` | what it understood: `{title, start, end, all_day, repeat}` |
| `calendar.add` | `{text, day?}` | |
| `calendar.delete` | `{file}` | |
| `calendar.jump` | `{text}` | `"2027-03-03"` or null |
| `calendar.clocks` | `{offset}` in minutes | `[{zone, city, hour, minute, days}]` |
| `calendar.refresh` | | downloads the feeds again |
| `timer.start` | `{kind, seconds, label}` | |
| `timer.stop` | | |
| `niri` | `{action, args}` | runs any niri action, e.g. `{"action":"FocusWindow","args":{"id":3}}` |
| `focus_app` | `{app}` | focuses its window, next one if it's already focused; answers false if it isn't running |
| `scratchpad.send` | `{id?}` | |
| `scratchpad.toggle` | | |
| `rules.pick` | | waits for a click on a window, answers `{app, title}` |
| `rules.preview` | `{rule}` | the KDL it makes |
| `outputs.apply` | `{monitors: [{name, mode: "2560x1440@144.000", scale, transform, x, y, vrr, off}]}` | live right away, goes back after 15 seconds |
| `outputs.confirm` | | keeps it |
| `outputs.revert` | | goes back now |
| `sensors.watch` | `{on}` | faster and fuller sensor readings until this connection closes |
| `process.quit` | `{pid, force}` | only your own programs |
| `volume` | `{what: up/down/mute/mic-mute/set, value?}` | |
| `brightness` | `{what: up/down/set, value?}` | |
| `caffeine` | `{on?}` | flips it if you leave `on` out |
| `nightlight` | `{on?}` | |
| `lock` | | locks the screen |
| `locked` | | the lock screen calls this once it covers everything |
| `power` | `{what: sleep/shutdown/restart/logout/hibernate}` | does it right away |
| `terminal` | `{command?: []}` | opens a terminal |
| `open` | `{path}` | opens a file or link with its app |
| `look.save` | `{path}` | writes a .waxwing file |
| `look.read` | `{path}` | `{name, changes: [{key, from, to}]}` without changing anything |
| `look.apply` | `{path}` | |
| `look.undo` | | |
| `plugins.list` | | `[{id, name, about, kind, uses[], on, path, main}]` |
| `clipboard.store` | `{kind, file}` | used by `waxwing clipboard-store` |
| `reload` | | reads the settings file again |
| `screenshot` | `{what: area/screen/window}` | |
