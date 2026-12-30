# Writing a plugin

A plugin is a folder with two files. It can add a widget to the bar or a panel.

**Plugins can do anything you can do.** They're programs, not themes. Only use
ones you trust, and read them first. They're usually short.

## The fast way

```
waxwing plugin new my-widget
waxwing plugin on my-widget
```

The second command prints how to put it on the bar. The files are in
`~/.config/waxwing/plugins/my-widget/`.

## plugin.toml

```toml
name = "Water"
about = "Reminds me to drink water"
kind = "bar"              # "bar" or "panel"
uses = ["notifications"]  # shown to people before they turn it on
main = "Main.qml"         # you can leave this out
```

The folder's name is the plugin's id. `uses` is a promise, not a lock. Nothing
stops a plugin from doing more than it says.

## Main.qml

Normal QML. Three properties get filled in if you have them:

| Property | What you get |
|---|---|
| `theme` | Colours, fonts and sizes: `theme.ink`, `theme.tip`, `theme.font`, `theme.textBar`, `theme.s2`, `theme.radiusButton` |
| `daemon` | Everything Waxwing knows, and a way to ask for things |
| `output` | The monitor's name, like `"DP-1"` (bar widgets only) |

They're empty for a moment at the start, so write `theme ? theme.ink : "gray"`.

Bar widgets need an `implicitWidth`. Panels need an `implicitHeight`, and the
width is set for you. Open a panel with `waxwing panel toggle my-widget`.

## Asking Waxwing for things

```qml
import QtQuick

Text {
    property var theme: null
    property var daemon: null
    readonly property var cpu: daemon?.sensors?.cpu
    implicitWidth: contentWidth + 16
    verticalAlignment: Text.AlignVCenter
    color: theme ? theme.ink : "gray"
    text: cpu ? Math.round(cpu.use) + "%" : ""

    MouseArea {
        anchors.fill: parent
        onClicked: daemon.ask("caffeine", { on: true }, (answer, error) => console.log(answer, error))
    }
}
```

`daemon.niri`, `daemon.config`, `daemon.palette`, `daemon.sensors` and the rest
are the topics in [protocol.md](protocol.md). They update by themselves, so
don't use a timer. That page also has every command for `daemon.ask`.

You can use Quickshell's own modules too, like `import Quickshell.Io` to run a program.

## When it breaks

- If the file has a mistake, the plugin is switched off and you get a message.
  The details are in `journalctl --user -b -u waxwing-shell`, or
  `~/.local/state/waxwing/shell.log` without systemd.
- If a plugin makes the whole bar crash three times in a minute, Waxwing starts
  without plugins. Fix it, then run `waxwing restart`.
- To see your changes, run `waxwing restart`.

This is version 1 of the plugin rules. The names in the table above won't
change without a note in the changelog.
