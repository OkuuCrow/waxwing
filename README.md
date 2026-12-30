<img src="assets/logo/waxwing-icon.svg" width="96" alt="A small bird with a flame for a crest">

# Waxwing

A desktop for Linux, built on the [niri](https://github.com/niri-wm/niri) window
manager. Windows sit side by side on a strip you scroll through, and the colours
follow your wallpaper.

A waxwing is a small bird. The tips of its wings look like they were dipped in
sealing wax, which is why your workspaces are candles.

![Two windows side by side, with the calendar open under the clock](docs/pictures/calendar.jpg)

## What it does

- **Workspaces are candles.** The lit one is where you are. More windows make a
  taller candle. You can switch to numbers, names, dots, app icons or a map.
- **The date opens a real calendar.** Type "dentist friday 3pm" to add something.
  It reads and writes normal .ics files, and has timers and world clocks.
- **CPU, GPU and RAM on the bar**, with temperatures. Click for graphs and the
  busiest programs. It works with AMD, Intel and NVIDIA, and doesn't wake up a
  laptop's sleeping graphics card.
- **Pinned apps** in the middle of the bar.
- **Colours from your wallpaper**, checked so text stays readable. They also go to
  GTK, Qt, terminals and editors, only if you say so. Or pick from 14 ready palettes.
- **A launcher** for apps, windows, files, settings, sums, units and emoji.
- **The rest of a desktop**: notifications, quick settings, clipboard history,
  screenshots, a lock screen, night light, idle and sleep, a scratchpad, and a
  Settings app with over 100 settings.
- **Make your own parts** with scripts (Waybar ones work) or small plugins.

Nothing goes online unless you turn it on. Your own `~/.config/niri` is never touched.

| | |
|---|---|
| ![Light mode with the launcher open](docs/pictures/launcher-light.jpg) | ![The wallpaper picker](docs/pictures/wallpaper.jpg) |
| ![The Settings app](docs/pictures/settings.jpg) | |

The colours in all of these come from the wallpaper behind the windows.

## Try it

This is version 0.1.0. **It hasn't been used on a real computer yet**, only in a
test window. [What was tested](docs/install.md#what-has-been-tested) has the
details. Keep your current desktop installed next to it.

```
./install.sh --dry-run    # shows what it would do
./install.sh
```

Then log out and pick Waxwing on the login screen. It's made for Debian, Ubuntu,
Fedora, openSUSE, Arch, Void, Alpine, Gentoo and NixOS. Some of them need an extra
step first, so read [the install guide](docs/install.md).

If something doesn't work, run `waxwing doctor`. It tells you what's wrong and
how to fix it.

## Read more

- [A five-minute tour](docs/tour.md), start here if niri is new to you
- [Coming from Waybar, GNOME or KDE](docs/coming-from.md)
- [Making it yours](docs/customize.md), and [every setting](docs/settings.md)
- [Writing a plugin](docs/plugins.md)
- [The waxwing command](docs/commands.md)
- [What's not built yet](docs/plan.md#not-built-yet)

## How it's put together

| Part | What it is |
|---|---|
| `crates/waxwingd` | The background program, in Rust. It talks to niri, reads the sensors, picks the colours and keeps the settings. |
| `crates/waxwing-cli` | The `waxwing` command |
| `shell/` | Everything you see, in QML for [Quickshell](https://quickshell.org) |
| `data/` | Settings list, shortcuts, palettes, colour templates, photos |
| `session/`, `packaging/` | The login entry and the packages |

The shell and the daemon send each other lines of JSON. [protocol.md](docs/protocol.md)
has all of them. Run the tests with `make check`.

## Credits

Designed and built by OkuuCrow and checked with AI.

- The flame and the wax in the logo are adapted from the niri logo, CC BY-SA 4.0.
  Waxwing isn't an official niri project.
- The fonts are Atkinson Hyperlegible Next and Mono by the Braille Institute, and
  Cherry Bomb One for the logo, all under the SIL Open Font License.
- The photographers are in [data/wallpapers](data/wallpapers/credits.json), CC BY-SA 4.0.

The code is GPL 3.0 or later, see [LICENSE](LICENSE). The logo is CC BY-SA 4.0.
