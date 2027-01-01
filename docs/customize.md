# Making it yours

Start with the Settings app (`Super+Alt+,`). Everything it changes is saved in
one text file, `~/.config/waxwing/waxwing.toml`. You can edit that yourself
too. It's read again when you save it, and your comments stay. If you make a
mistake, Waxwing keeps using the last good version and tells you the line.

[settings.md](settings.md) lists every setting. This page is about the things
that only exist in the file.

## How playful it is

Settings, Looks has seven looks to start from, and "Surprise me" rolls the dice. After
that, change single things:

| To change | Go to |
|---|---|
| How much moves, and how fast | Animations |
| How windows open and close | Animations. Point at a picture to see it play |
| Dripping wax, flames, loose feathers and sparks | Animations, near the bottom |
| The bar's shape | Bar |
| The mouse cursor | Cursors |
| Icons of apps and folders | App icons |
| Candles, berries, numbers, dots | Workspaces |
| How much colour, corners, shadows | Text and look |
| How pictures change, and weather | Wallpaper |
| The volume candle, and sounds | Pop-ups and sounds |
| What the bird wears, and the 3D one | The bird |
| Bars that dance to music | Dancing bars |

If something gets in your way, turn off only that. "Animations: Off" stops
everything at once.

Weather needs the graphics card all the time you can see it. It stops when windows
cover it, on battery (unless you say otherwise) and in game mode.

Fireworks and lanterns look best on a dark picture. "Darken the picture" on the same page helps.

## Mouse cursors and app icons

Settings has a page for each, Cursors and App icons. They show every theme on your computer.
Waxwing brings two cursors, one dark and one light. To get more:

- **From the KDE Store.** Type a name and press Find, or paste a link like
  `https://store.kde.org/p/1197198`. Click a picture, then the file you want. Many have one file
  for each colour. What you type goes to `api.kde-look.org`, and only when you press Find.
- **From a file.** A .tar.gz, .tar.xz or .zip that you downloaded. Zip files need `unzip`.

They go to `~/.local/share/icons`, so your other desktops can use them too. Anybody can upload to
the store, so Waxwing only takes real cursors or pictures out of a download, plus the name and licence.
Windows cursors (.cur and .ani) don't work here.

Icon themes can be big. Papirus is 30 MB to download and more than 200 MB on your disk.

Some programs only read the cursor or the icons when they start. Open them again after changing them.
Programs made with Qt need `qt6ct` for the icons.

## The 3D bird

Turn it on in Settings, The bird, or with `waxwing bird spin on`. Scroll on it to turn it by hand.

It doesn't use your graphics card for 3D. One whole turn is 96 small pictures on one
sheet (120 KB), and the bar shows the next one 12 times a second. The bird also has its own
tiny window, so niri only redraws that small square and not the whole bar. It stops when
something is fullscreen, in game mode, during Do Not Disturb, and on battery unless you say otherwise. To
use even less, let it turn once a minute or only when you point at it.

The model is made by a script, `tools/bird3d/model.py`. Changing it needs Blender.

## Automations

Settings, Automations is the easy way. In the file they look like this:

```toml
[[automations]]
name = "Focus"
when = "focus"          # time app monitor wifi unplugged low dark focus locked
do = "look"             # quiet look wallpaper dark light nightlight game open say setting run
look = "quiet"

[[automations]]
name = "School night"
when = "time"
from = "22:00"
to = "07:00"
days = "weekdays"       # or weekend, or mon,tue
do = "setting"
setting = "nightlight.on"
value = "true"
```

Waxwing looks every three seconds. When it's over, things go back to how they were, unless
you changed them yourself in the meantime. `keep = true` leaves them.

## Your own window animation

You can also write your own window animation. They're small GLSL programs like the
ones in `data/effects/`. Put yours in `user.kdl` the way
[niri's page about it](https://niri-wm.github.io/niri/Configuration%3A-Animations.html)
shows, and it wins over ours.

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
`picker` `dnd` `notifications` `nightlight` `capture` `notes` `updates` `drives`
`phone` `arrangements` `screentime` `game` `keyboard` `todo`
`focus` `weather` `bars` `battery` `space`, plus `script:name` and
`plugin:id`.

`updates` and `drives` hide when there's nothing to show. `updates` only looks when you
turn that on in Settings, Extras, or when you ask it to.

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

`on` can be `wallpaper`, `palette`, `lock`, `unlock`, `monitors`, `workspace` or `battery`.

`battery` runs when it goes past 20, 10 or 5 percent, and when you plug in or
unplug. Your command gets `WAXWING_BATTERY` (like `20`) and `WAXWING_CHARGING`
(`yes` or `no`).

## Saved workspaces

`waxwing workspace save homework` writes `~/.config/waxwing/arrangements/homework.json`.
It holds the apps, their order and their widths. It doesn't know which file or
page was open in them. You can edit it, and copy it to another computer.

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
