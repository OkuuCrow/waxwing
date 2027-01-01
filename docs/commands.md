# Commands

Everything you can click in Waxwing also works as a command. Keyboard
shortcuts use these too, so you can put any of them in your own shortcuts.

Add `--json` to anything that prints a list or a value, and you get JSON for
your scripts. `waxwing <command> --help` explains one command.
When something goes wrong, you get a message and exit code 1.

## A few to try

```
waxwing set bar.height 40
waxwing set system.show cpu,ram
waxwing wallpaper set ~/Pictures/beach.jpg
waxwing colour from c8515f
waxwing calendar add dentist tomorrow 2pm for 1h
waxwing timer 10 green tea
waxwing doctor
```

## Starting and stopping

| Command | What it does |
|---|---|
| `waxwing start` | Starts Waxwing. If it's already running, nothing happens. |
| `waxwing stop` | Closes the bar, panels and background service. Your windows stay open. |
| `waxwing restart` | Stops and starts again. Also gets you out of safe mode. |
| `waxwing status` | Shows what's running and any mistakes in your settings. |
| `waxwing version` | Shows the version. |

If the bar crashes, it comes back by itself. After three crashes in a minute it
starts in safe mode, with default settings and no plugins. When there's no
systemd or dinit, the logs are in `~/.local/state/waxwing/`. With systemd, use
`journalctl --user -b -u waxwing-shell`.

## Settings

| Command | What it does |
|---|---|
| `waxwing settings [page]` | Opens the Settings app. |
| `waxwing get [setting]` | Shows one setting, or all of them. |
| `waxwing set <setting> <value>` | Changes a setting. |
| `waxwing reset <setting>` | Puts a setting back to normal. |
| `waxwing reload` | Reads your settings file again and tells you about mistakes. |

Every setting is listed in [settings.md](settings.md). How to write values:

- Switches: `on` or `off`
- Lists: `cpu,ram`, or `'["cpu", "ram"]'` when an item has a comma in it
- Colours: `c8515f`, or `'#c8515f'` with quotes, because `#` starts a comment in the terminal
- Tables: JSON

## The bar, launcher and panels

| Command | What it does |
|---|---|
| `waxwing launcher toggle` | Opens or closes the launcher. |
| `waxwing launcher clipboard` | Opens it with your clipboard history. |
| `waxwing launcher emoji` | Opens it with emoji. |
| `waxwing panel toggle <name>` | Opens or closes a panel. `open` and `close` work too. |
| `waxwing keys` | Shows every keyboard shortcut. |
| `waxwing pin <number>` | Opens a pinned app, counted from the left. |
| `waxwing edit-bar` | Lets you drag things around on the bar. |
| `waxwing edit-desktop` | Lets you add things to the desktop and drag them around. |
| `waxwing dnd on` | Turns on Do Not Disturb. Also `off`, `toggle` and `status`. |

The panels are `calendar`, `system`, `quick`, `notifications`, `wallpaper`,
`tray`, `media`, `capture`, `notes`, `updates`, `drives`, `phone`, `arrangements`
`screentime`, `todo`, `weather`, `focus` and `battery`. Plugins can add more.

## Locking and power

| Command | What it does |
|---|---|
| `waxwing lock` | Locks the screen. |
| `waxwing lock --wait` | Same, but only finishes when the screen is really covered. |
| `waxwing power` | Opens the power menu. |
| `waxwing power sleep` | Does it right away. Also `shutdown`, `restart`, `logout` and `hibernate`. |

If the file that checks your password is missing, `waxwing lock` refuses and
says so. Otherwise you couldn't get back in. `waxwing doctor` shows the fix.

## Wallpaper and colours

| Command | What it does |
|---|---|
| `waxwing wallpaper set <file>` | Uses a picture. Add `--monitor DP-1` for one monitor only. |
| `waxwing wallpaper next` | Uses the next picture from your folders. |
| `waxwing wallpaper list` | Lists your pictures. A star marks the one in use. |
| `waxwing wallpaper current` | Shows where the picture in use is. |
| `waxwing colour pick` | Click on the screen to copy a colour. |
| `waxwing colour from <hex>` | Makes all the colours from this one. |
| `waxwing colour palettes` | Lists the ready-made palettes. |
| `waxwing colour show` | Shows the colours in use. |
| `waxwing apps list` | Lists the apps that can use your colours. |
| `waxwing apps connect <id>` | Adds Waxwing's colours to that app's settings, and keeps a copy of the old file. |

`waxwing color` works too. To use a ready-made palette:

```
waxwing set colour.palette nord
waxwing set colour.source palette
```

## Sound, screen and media

| Command | What it does |
|---|---|
| `waxwing volume up` | Also `down`, and `mute` which flips. |
| `waxwing volume mic-mute` | Mutes or unmutes the microphone. |
| `waxwing volume set <percent>` | From 0 to 150. |
| `waxwing brightness up` | Also `down`. |
| `waxwing brightness set <percent>` | From 1 to 100. |
| `waxwing media play-pause` | Also `next` and `previous`. |
| `waxwing nightlight on` | Warm colours. Also `off` and `toggle`. |
| `waxwing caffeine on` | Keeps the computer awake. Also `off` and `toggle`. |

## Windows, apps and screenshots

| Command | What it does |
|---|---|
| `waxwing scratchpad send` | Hides the window you're using. |
| `waxwing scratchpad toggle` | Brings it back, or hides it again. |
| `waxwing workspace name <text>` | Names this workspace. Use `""` to take the name away. |
| `waxwing workspace save <name>` | Remembers the apps here and how they're lined up. |
| `waxwing workspace open <name>` | Opens them again on a new workspace. Also `list` and `delete`. |
| `waxwing reopen` | Opens the app you closed last. |
| `waxwing sticky` | Keeps this window on every workspace. Run it again to stop. |
| `waxwing game on` | Turns off animations and notifications and keeps the screen on. Also `off` and `toggle`. |
| `waxwing terminal [command]` | Opens a terminal. Without a command, this works even when Waxwing is stopped. |
| `waxwing files` | Opens your home folder. |

## Capture

| Command | What it does |
|---|---|
| `waxwing screenshot area` | Also `screen` and `window`. |
| `waxwing annotate <file>` | Opens a picture so you can draw on it. |
| `waxwing record area` | Also `screen` and `gif`. Run it again to stop, or use `stop`. |
| `waxwing copy-text` | Drag over text you can't select, and it's copied. |
| `waxwing read-code` | Drag over a QR code, and what's in it is copied. |
| `waxwing ruler` | Drag to measure something. |

Recording, text and codes need a few extra programs. `waxwing doctor` tells you which.

## Clipboard

| Command | What it does |
|---|---|
| `waxwing clipboard list` | Lists what you copied, newest first. A star means pinned. |
| `waxwing clipboard copy <number>` | Copies something from that list again. |
| `waxwing clipboard clear` | Forgets everything that isn't pinned. |
| `waxwing clipboard private on` | Stops remembering until you turn it `off`. |

Passwords copied from a password manager are never saved, as long as the
password manager marks them.

## The computer

| Command | What it does |
|---|---|
| `waxwing updates` | Lists what can be updated and the command for it. It installs nothing. |
| `waxwing hotspot on` | Shares your internet over Wi-Fi and prints the password. Also `off`. |
| `waxwing keyboard` | Shows or hides the on-screen keyboard. |

## Calendar and timers

| Command | What it does |
|---|---|
| `waxwing calendar add <words>` | Adds an event in your own words. |
| `waxwing calendar list` | Shows the next 7 days. Change that with `--days 30`. |
| `waxwing calendar jump <words>` | Tells you the date of something like `next friday`. |
| `waxwing timer <minutes> [name]` | Starts a timer. |
| `waxwing focus` | Lights a focus candle. `skip` goes on to the next part, and `stats` shows your week. |
| `waxwing break` | Look away from the screen for a moment. |
| `waxwing timer-stop` | Stops the timer. |

## Every day

| Command | What it does |
|---|---|
| `waxwing todo add <words>` | Like `waxwing todo add essay friday 5pm`. End with ` !` if it's important. |
| `waxwing todo list` | Shows the list with numbers. |
| `waxwing todo done <number>` | Finishes one. Again to take that back. Also `delete`, and `clear` for everything that's done. |
| `waxwing weather` | Shows the forecast. |
| `waxwing weather set <place>` | Turns it on for a place. It uses the first one it finds and says which. Also `off`. |
| `waxwing backup save <file>` | Puts your settings, notes, lists, looks, plugins and calendars in one file. |
| `waxwing backup restore <file>` | Puts them back. What you have now is saved first. Only open backups you made. |
| `waxwing cursor list` | Your mouse cursors. The one with a star is in use. |
| `waxwing cursor use <name>` | Use one of them. |
| `waxwing cursor find <words>` | Looks in the KDE Store. |
| `waxwing cursor get <number> [file]` | Downloads one and uses it. A store.kde.org link works too. |
| `waxwing cursor import <file>` | The same with a file you have. |
| `waxwing cursor remove <name>` | Deletes one that came from the store or a file. |
| `waxwing icons list` | The same commands for app icons: `use`, `find`, `get`, `import` and `remove`. |
| `waxwing bird spin on` | The 3D bird. Also `off`. |
| `waxwing bird wear scarf` | Also `auto`, `none`, `bowtie`, `glasses`, `headphones`, `party`, `santa`, `crown` and `flower`. |

## Looks

A look is one `.waxwing` file with your colours, layout and wallpaper.

| Command | What it does |
|---|---|
| `waxwing look save <file>` | Saves your look. |
| `waxwing look show <file>` | Shows what a look would change. |
| `waxwing look apply <file>` | Uses a look. |
| `waxwing look list` | Lists the ones that come with Waxwing. |
| `waxwing look use bonfire` | Uses one of those. It keeps your colours, wallpaper and widgets. |
| `waxwing look surprise` | Rolls the dice for everything that's only for fun. |
| `waxwing look undo` | Goes back to how it was before the last look. |

## Plugins

| Command | What it does |
|---|---|
| `waxwing plugin list` | Lists your plugins. |
| `waxwing plugin on <id>` | Turns one on. Also `off`. |
| `waxwing plugin new <name>` | Makes a small working bar widget for you to change. |

Plugins can do anything you can do, so only turn on ones you trust. A bar
widget also needs a place on the bar. `waxwing plugin on` shows you how.

## When something doesn't work

`waxwing doctor` checks everything Waxwing needs. Each line says pass, warning
or fail, and shows the command that fixes it on your distro. The exit code is 1
if anything failed.

`waxwing doctor --report` also saves `waxwing-report.txt` in the folder you're
in (or give it a file name). Your username, computer name, home folder and
Wi-Fi names are taken out, so you can post it when asking for help. Read it
first anyway.

## Completing commands with Tab

```
waxwing completions bash > ~/.local/share/bash-completion/completions/waxwing
waxwing completions fish > ~/.config/fish/completions/waxwing.fish
waxwing completions zsh  > a folder in your $fpath, with the name _waxwing
```
