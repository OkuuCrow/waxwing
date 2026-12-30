#!/usr/bin/env python3
"""Writes data/settings.json, the one list of every setting.

The daemon uses it for defaults and checking, the Settings app draws its pages
from it, and docs/settings.md is made from it. Add a setting here and all
three get it.
"""
import json, os

S = []
def add(page, key, kind, default, label, help="", **more):
    S.append(dict(page=page, key=key, type=kind, default=default, label=label, help=help, **more))
def pick(*pairs):
    return [dict(value=v, label=l) for v, l in pairs]

# ---- Look
P = "Look"
add(P, "look.font", "text", "Atkinson Hyperlegible Next", "Interface font")
add(P, "look.mono_font", "text", "Atkinson Hyperlegible Mono", "Font for changing numbers")
add(P, "look.text_scale", "float", 1.0, "Text size", "Makes all text bigger or smaller.", min=0.8, max=2.0, step=0.05)
add(P, "look.motion", "choice", "normal", "Animations", options=pick(("normal", "Normal"), ("reduced", "Reduced"), ("off", "Off")))
add(P, "look.blur", "bool", False, "Blur behind panels", "Uses more GPU power. Needs niri 26.04 or newer.")
add(P, "look.panel_opacity", "float", 1.0, "Panel opacity", min=0.5, max=1.0, step=0.05)
add(P, "look.big_targets", "bool", False, "Larger buttons", "Makes everything you click bigger.")
add(P, "look.icon_theme", "text", "", "App icon theme", "Leave empty to use the system one.")
add(P, "look.cursor_theme", "text", "", "Cursor theme", "Leave empty to use the system one.")
add(P, "look.cursor_size", "int", 24, "Cursor size", min=16, max=96, step=4)

# ---- Colour
P = "Colour"
add(P, "colour.source", "choice", "wallpaper", "Colours come from", options=pick(("wallpaper", "Wallpaper"), ("picked", "A colour I pick"), ("palette", "A ready-made palette")))
add(P, "colour.picked", "color", "#c8515f", "Picked colour")
add(P, "colour.palette", "palette", "waxwing", "Ready-made palette")
add(P, "colour.swatch", "int", 0, "Which wallpaper colour", "0 is the best match. 1 to 4 are other colours found in the picture.", min=0, max=4, step=1)
add(P, "colour.pinned", "bool", False, "Keep these colours", "Changing the wallpaper won't change the colours.")
add(P, "colour.strength", "float", 0.6, "Strength", "From nearly grey to very vivid.", min=0.0, max=1.0, step=0.05)
add(P, "colour.high_contrast", "bool", False, "Higher contrast")
add(P, "colour.mode", "choice", "dark", "Light or dark", options=pick(("dark", "Dark"), ("light", "Light"), ("sunset", "Follow the sun")))
add(P, "colour.sunrise", "text", "07:00", "Light starts at", "Used by \"Follow the sun\" when no location is set.")
add(P, "colour.sunset", "text", "18:30", "Dark starts at")
add(P, "colour.latitude", "float", 0.0, "Latitude", "Set both to work out real sunrise and sunset. Stays on this computer.", min=-90, max=90, step=0.1)
add(P, "colour.longitude", "float", 0.0, "Longitude", min=-180, max=180, step=0.1)
add(P, "colour.apps", "list", ["niri", "gtk", "qt"], "Apps that get these colours", "See the App colours page.", hidden=True)

# ---- Wallpaper
P = "Wallpaper"
add(P, "wallpaper.path", "text", "", "Current wallpaper", hidden=True)
add(P, "wallpaper.light_path", "text", "", "Wallpaper for light mode", "Leave empty to use the same one.")
add(P, "wallpaper.folders", "list", ["~/Pictures/Wallpapers", "~/Pictures"], "Folders to look in")
add(P, "wallpaper.fill", "choice", "fill", "How it fits", options=pick(("fill", "Fill"), ("fit", "Fit"), ("center", "Centre"), ("tile", "Tile"), ("stretch", "Stretch")))
add(P, "wallpaper.slideshow", "bool", False, "Slideshow")
add(P, "wallpaper.slideshow_minutes", "int", 30, "Minutes per picture", min=1, max=1440, step=5)
add(P, "wallpaper.monitors", "table", {}, "Different picture per monitor", hidden=True)

# ---- Bar
P = "Bar"
add(P, "bar.edge", "choice", "top", "Where the bar sits", options=pick(("top", "Top"), ("bottom", "Bottom")))
add(P, "bar.height", "int", 34, "Height", min=26, max=64, step=1)
add(P, "bar.auto_hide", "bool", False, "Hide until the pointer reaches the edge")
add(P, "bar.left", "list", ["menu", "workspaces", "window-title"], "Left side", hidden=True)
add(P, "bar.center", "list", ["pins"], "Middle", hidden=True)
add(P, "bar.right", "list", ["media", "system", "tray", "privacy", "status", "clock"], "Right side", hidden=True)
add(P, "bar.monitor", "table", {}, "Changes for one monitor", hidden=True)
add(P, "bar.title_length", "int", 280, "Longest window title", "In pixels.", min=80, max=800, step=20)
add(P, "bar.tray_hidden", "list", [], "Tray icons to tuck away", "Write part of the app's name.")

# ---- Workspaces
P = "Workspaces"
add(P, "workspaces.style", "choice", "candles", "How workspaces look", options=pick(("candles", "Candles"), ("numbers", "Numbers"), ("names", "Names"), ("dots", "Dots"), ("icons", "App icons"), ("strip", "Strip map")))
add(P, "workspaces.show_others", "bool", False, "Show other monitors' workspaces")
add(P, "workspaces.scroll", "bool", True, "Scroll on the bar to switch")

# ---- Pinned apps
P = "Pinned apps"
add(P, "pins.apps", "list", ["firefox", "org.mozilla.firefox", "org.gnome.Nautilus", "org.kde.dolphin", "thunar", "foot", "Alacritty", "kitty"], "Pinned apps", "Apps that aren't installed are skipped. Drag them on the bar to reorder.")
add(P, "pins.icon_size", "int", 20, "Icon size", min=14, max=40, step=1)
add(P, "pins.show_running", "bool", True, "Also show running apps that aren't pinned")

# ---- System readings
P = "System readings"
add(P, "system.show", "list", ["cpu", "gpu", "ram"], "Show on the bar", "cpu, gpu, ram, disk, net")
add(P, "system.style", "choice", "number", "Shown as", options=pick(("number", "Numbers"), ("graph", "Small graphs")))
add(P, "system.only_when_high", "bool", False, "Hide until something is high")
add(P, "system.temperature", "choice", "c", "Temperature in", options=pick(("c", "Celsius"), ("f", "Fahrenheit")))
add(P, "system.interval", "int", 2, "Seconds between readings", min=1, max=30, step=1)
add(P, "system.warn_use", "int", 90, "Warn above this much use", "Percent.", min=50, max=100, step=5)
add(P, "system.warn_cpu", "int", 85, "Warn above this CPU temperature", "Always in Celsius.", min=50, max=110, step=1)
add(P, "system.warn_gpu", "int", 83, "Warn above this GPU temperature", min=50, max=110, step=1)
add(P, "system.warn_ram", "int", 80, "Warn above this RAM temperature", min=40, max=100, step=1)

# ---- Calendar
P = "Date and calendar"
add(P, "clock.format", "text", "", "Bar format", "Leave empty for your language's normal format. Example: ddd d MMM  HH:mm")
add(P, "clock.hours", "choice", "auto", "Clock", options=pick(("auto", "Same as my language"), ("24", "24 hour"), ("12", "12 hour")))
add(P, "clock.seconds", "bool", False, "Show seconds")
add(P, "calendar.week_numbers", "bool", False, "Week numbers")
add(P, "calendar.first_day", "choice", "auto", "Week starts on", options=pick(("auto", "Same as my language"), ("monday", "Monday"), ("sunday", "Sunday"), ("saturday", "Saturday")))
add(P, "calendar.folder", "text", "~/.local/share/calendars", "Calendar folder", "One folder per calendar, one .ics file per event. Works with khal and vdirsyncer.")
add(P, "calendar.feeds", "list", [], "Calendar links to follow", "Web addresses that end in .ics. Each one is downloaded once an hour from the address you write here.")
add(P, "calendar.remind_minutes", "int", 10, "Remind me this many minutes before", "0 turns reminders off.", min=0, max=120, step=5)
add(P, "calendar.world_clocks", "list", ["Europe/London", "Asia/Seoul"], "World clocks", "Names such as Europe/London.")
add(P, "calendar.birthday", "text", "", "Your birthday", "Month and day, like 04-23.")
add(P, "calendar.focus_minutes", "int", 25, "Focus timer length", min=5, max=120, step=5)

# ---- Notifications
P = "Notifications"
add(P, "notifications.dnd", "bool", False, "Do Not Disturb")
add(P, "notifications.dnd_from", "text", "", "Quiet from", "Like 22:00. Leave empty for no schedule.")
add(P, "notifications.dnd_to", "text", "", "Quiet until")
add(P, "notifications.dnd_sharing", "bool", True, "Quiet while sharing the screen")
add(P, "notifications.dnd_fullscreen", "bool", True, "Quiet while something is fullscreen")
add(P, "notifications.seconds", "int", 6, "Stay on screen for", "Seconds.", min=2, max=60, step=1)
add(P, "notifications.corner", "choice", "top-right", "Where they show", options=pick(("top-right", "Top right"), ("top-left", "Top left"), ("bottom-right", "Bottom right"), ("bottom-left", "Bottom left")))
add(P, "notifications.keep", "int", 100, "How many to remember", min=0, max=1000, step=50)
add(P, "notifications.never", "list", [], "Apps that never notify")
add(P, "notifications.quiet", "list", [], "Apps that go straight to history")

# ---- Lock and power
P = "Lock and power"
add(P, "lock.minutes", "int", 10, "Lock after", "Minutes without input. 0 is never.", min=0, max=180, step=1)
add(P, "lock.screen_off_minutes", "int", 12, "Turn the screen off after", min=0, max=180, step=1)
add(P, "lock.sleep_minutes", "int", 0, "Sleep after", min=0, max=600, step=5)
add(P, "lock.battery_minutes", "int", 5, "Lock after, on battery", min=0, max=180, step=1)
add(P, "lock.battery_screen_off_minutes", "int", 6, "Turn the screen off after, on battery", min=0, max=180, step=1)
add(P, "lock.battery_sleep_minutes", "int", 15, "Sleep after, on battery", min=0, max=600, step=5)
add(P, "lock.before_sleep", "bool", True, "Lock before sleeping")
add(P, "lock.show_notifications", "choice", "count", "Notifications on the lock screen", options=pick(("none", "None"), ("count", "Only how many")))
add(P, "lock.fingerprint", "bool", False, "Also accept a fingerprint", "Needs fprintd and an enrolled finger.")
add(P, "lock.on_lid_close", "bool", True, "Lock when the lid closes")
add(P, "power.confirm_seconds", "int", 5, "Time to change your mind", "Seconds before a shutdown or restart happens.", min=0, max=30, step=1)

# ---- Night light
P = "Night light"
add(P, "nightlight.on", "bool", False, "Night light")
add(P, "nightlight.temperature", "int", 4000, "Warmth", "Lower is more orange.", min=2000, max=6000, step=100)
add(P, "nightlight.follow_sun", "bool", False, "Only after dark")

# ---- Windows
P = "Windows"
add(P, "windows.gaps", "int", 10, "Space between windows", min=0, max=64, step=1)
add(P, "windows.border", "int", 2, "Border width", min=0, max=12, step=1)
add(P, "windows.radius", "int", 8, "Corner radius", min=0, max=24, step=1)
add(P, "windows.shadow", "bool", False, "Shadows")
add(P, "windows.titlebars", "bool", False, "Let apps draw their own title bars")
add(P, "windows.default_width", "float", 0.5, "New windows take", "1 is the whole screen.", min=0.2, max=1.0, step=0.05)
add(P, "windows.center", "choice", "never", "Centre the focused column", options=pick(("never", "Never"), ("on-overflow", "When it doesn't fit"), ("always", "Always")))
add(P, "windows.focus_follows_mouse", "bool", False, "Focus follows the pointer")
add(P, "windows.tap_super", "bool", True, "Tap Super for the overview", "Needs niri 26.12.")
add(P, "windows.hot_corner", "bool", True, "Top left corner opens the overview")
add(P, "windows.rules", "tables", [], "Rules", hidden=True)
add(P, "windows.shortcuts", "tables", [], "Your own shortcuts", hidden=True)

# ---- Keyboard and touchpad
P = "Keyboard and touchpad"
add(P, "input.layouts", "text", "", "Keyboard layouts", "Like us,ru. Leave empty to use the system's.")
add(P, "input.options", "text", "", "Keyboard options", "XKB options, like compose:ralt,ctrl:nocaps")
add(P, "input.repeat_delay", "int", 600, "Wait before repeating", "Milliseconds.", min=150, max=1500, step=50)
add(P, "input.repeat_rate", "int", 25, "Repeat speed", "Characters per second.", min=5, max=100, step=5)
add(P, "input.tap", "bool", True, "Tap to click")
add(P, "input.natural_scroll", "bool", True, "Natural scrolling on the touchpad")
add(P, "input.pointer_speed", "float", 0.0, "Pointer speed", min=-1.0, max=1.0, step=0.1)

# ---- Launcher
P = "Launcher"
add(P, "launcher.files", "bool", True, "Search files")
add(P, "launcher.file_folders", "list", ["~"], "Folders to search")
add(P, "launcher.max_results", "int", 9, "Results shown", min=4, max=20, step=1)
add(P, "launcher.terminal", "text", "", "Terminal", "Leave empty to use the first one found.")
add(P, "launcher.web", "tables", [{"key": "w", "name": "Wikipedia", "url": "https://en.wikipedia.org/w/index.php?search=%s"}], "Web searches", hidden=True)

# ---- Clipboard
P = "Clipboard"
add(P, "clipboard.on", "bool", True, "Remember what I copy")
add(P, "clipboard.keep", "int", 100, "How many to remember", min=10, max=1000, step=10)
add(P, "clipboard.clear_days", "int", 7, "Forget after", "Days. 0 is never. Pinned ones stay.", min=0, max=365, step=1)
add(P, "clipboard.images", "bool", True, "Remember pictures too")

# ---- Advanced
P = "Advanced"
add(P, "hooks", "tables", [], "Run a command when something happens", hidden=True)
add(P, "plugins.enabled", "list", [], "Plugins that are on", hidden=True)
add(P, "widgets.script", "tables", [], "Script widgets", hidden=True)
add(P, "displays.saved", "tables", [], "Saved monitor setups", hidden=True)
add(P, "tokens", "table", {}, "Design token changes", hidden=True)
add(P, "firstrun.done", "bool", False, "First run finished", hidden=True)

here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
with open(os.path.join(here, "data/settings.json"), "w") as f:
    json.dump(S, f, indent=1, ensure_ascii=False); f.write("\n")

# The settings page of the docs comes from the same list.
with open(os.path.join(here, "docs/settings.md"), "w") as f:
    f.write("# Every setting\n\nThese all go in `~/.config/waxwing/waxwing.toml`. The part before the dot is the `[section]`.\n"
            "You can also use `waxwing get bar.height`, `waxwing set bar.height 40` and `waxwing reset bar.height`.\n\n"
            "This page is made by `tools/make_schema.py`.\n")
    page = None
    for s in S:
        if s["page"] != page:
            page = s["page"]
            f.write(f"\n## {page}\n\n| Setting | Default | What it does |\n|---|---|---|\n")
        text = s["label"] + (". " + s["help"] if s["help"] else "")
        if s["type"] == "choice":
            text += " One of: " + ", ".join(f"`{o['value']}`" for o in s["options"]) + "."
        f.write(f"| `{s['key']}` | `{json.dumps(s['default'], ensure_ascii=False)}` | {text} |\n".replace("||", "|"))
print(len(S), "settings")
