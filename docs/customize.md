# Making it yours

Start with the Settings app (`Super+Alt+,`). Everything it changes is saved in
one text file, `~/.config/waxwing/waxwing.toml`. You can edit that yourself
too. It's read again when you save it, and your comments stay. If you make a
mistake, Waxwing keeps using the last good version and tells you the line.

[settings.md](settings.md) lists every setting. This page is about the things
that only exist in the file.

## The bar

```toml
[bar]
left = ["menu", "workspaces", "window-title"]
center = ["pins"]
right = ["media", "system", "tray", "privacy", "status", "clock"]

# Only for one monitor
[bar.monitor."DP-2"]
right = ["clock"]
```

The widgets: `menu` `workspaces` `strip` `window-title` `pins` `media` `system`
`tray` `privacy` `status` `clock` `timer` `layout` `caffeine` `clipboard`
`picker` `dnd` `notifications` `nightlight` `space`, plus `script:name` and
`plugin:id`.

## Show what a script prints

```toml
[[widgets.script]]
name = "mail"
run = "~/bin/unread-mail.sh"
every = 60                 # seconds. 0 means the script keeps running
click = "thunderbird"
right_click = "notify-send hi"
```

Then put `"script:mail"` on the bar. The script can print plain text, or the
same JSON that Waybar uses:

```json
{"text": "3", "tooltip": "3 unread", "class": "warning"}
```

`warning` and `critical` change the colour. Printing nothing hides the widget.

## Run something when something happens

```toml
[[hooks]]
on = "wallpaper"
run = "cp \"$WAXWING_WALLPAPER\" ~/current-wallpaper"
```

`on` can be `wallpaper`, `palette`, `lock`, `unlock`, `monitors` or `workspace`.

## Design tokens

These change sizes, corners and timing everywhere at once.

```toml
[tokens]
radius_panel = 0
radius_button = 0
radius_field = 0
```

| Token | Normal | What it is |
|---|---|---|
| `text_body` `bar_text` `text_small` `text_heading` | 13, 12, 11, 18 | Text sizes |
| `radius_panel` `radius_button` `radius_field` | 10, 6, 4 | Corners |
| `space_1` `space_2` `space_3` `space_4` | 4, 8, 12, 18 | Gaps |
| `control` | 30 | Height of buttons and rows |
| `open_ms` `close_ms` | 160, 110 | How long panels take |

## Your own niri config

`~/.config/waxwing/niri/user.kdl` is normal niri config. It's read last, so it
wins over everything Waxwing makes.

```kdl
binds {
    Mod+T { spawn "kitty"; }
}
window-rule {
    match app-id="mpv"
    open-floating true
}
```

If it has a mistake, niri keeps the old config and Waxwing shows a message.

## Colours for more apps

Settings, App colours has 15 apps. To add another one, make
`~/.config/waxwing/templates/apps.json`:

```json
[{
  "id": "mako",
  "name": "Mako",
  "files": [["mako.conf", "~/.config/mako/colours"]],
  "note": "Run makoctl reload to see it."
}]
```

and next to it `mako.conf`:

```
background-color={{ground}}
text-color={{ink}}
border-color={{tip}}
```

The names are `ground` `raised` `line` `ink` `ink_soft` `tip` `on_tip` `tail`
`good` `warn` `hot`, and `t0` to `t15` for the terminal colours. `{{tip.bare}}`
leaves out the `#`, and `{{tip.rgb}}` gives `200,81,95`.

Turn it on with the App colours page, or `waxwing set colour.apps niri,gtk,qt,mako`.

## Share it

`waxwing look save winter.waxwing` puts your colours, layout and wallpaper in one
file. It never holds commands, plugins, your location or calendar links, so
opening somebody else's look can't run anything. `waxwing look show` lists what
it would change first.
