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
add(P, "look.lively", "choice", "lively", "How much colour", "Quiet only colours what's switched on. Lively colours icons, tiles and headings too.", options=pick(("quiet", "Quiet"), ("some", "Some"), ("lively", "Lively")))
add(P, "look.corners", "int", 16, "Panel corners", "0 is square.", min=0, max=28, step=2)
add(P, "look.shadow", "bool", True, "Shadows under panels")
add(P, "look.outline", "bool", False, "A thin line around panels")
add(P, "look.blur", "bool", False, "Blur behind panels", "Uses more GPU power. Needs niri 26.04 or newer.")
add(P, "look.panel_opacity", "float", 1.0, "Panel opacity", min=0.5, max=1.0, step=0.05)
add(P, "look.big_targets", "bool", False, "Larger buttons", "Makes everything you click bigger.")

# ---- Cursors
P = "Cursors"
add(P, "look.cursor_theme", "text", "Waxwing", "Cursor theme", "Leave empty to use the system one.")
add(P, "look.cursor_size", "int", 24, "Cursor size", min=16, max=96, step=4)

# ---- App icons
P = "App icons"
add(P, "look.icon_theme", "text", "", "App icon theme", "Leave empty to use the system one.")

# ---- Animations
P = "Animations"
add(P, "look.motion", "choice", "playful", "Animations", "Playful things bounce a little. Reduced is short and has no bouncing.", options=pick(("playful", "Playful"), ("normal", "Smooth"), ("reduced", "Reduced"), ("off", "Off")))
add(P, "look.speed", "float", 1.0, "Speed", "2 is twice as fast.", min=0.4, max=2.5, step=0.1)
WINDOW = [("grow", "Grow"), ("pop", "Pop"), ("feather", "Feather"), ("wax", "Wax"), ("flame", "Flame"), ("ripple", "Ripple"), ("tiles", "Tiles"), ("curtain", "Curtain"), ("swirl", "Swirl"), ("random", "Surprise me")]
add(P, "windows.open_effect", "choice", "pop", "Windows open with", "Surprise me picks another one every hour.", options=pick(*WINDOW))
add(P, "windows.close_effect", "choice", "pop", "Windows close with", options=pick(*WINDOW))
add(P, "look.flames", "choice", "still", "Flames", "On the workspace candles, the volume, the lock screen and the bird. Moving ones flicker, smoke and make sparks.", options=pick(("moving", "Moving"), ("still", "Still"), ("none", "None")))
add(P, "workspaces.fly", "bool", True, "The flame flies to the next candle")
add(P, "look.loose", "bool", False, "Loose feathers and sparks on the bird")
add(P, "pins.magnify", "bool", True, "Pinned apps grow under the pointer")

# ---- The bird
P = "The bird"
add(P, "look.bird", "bool", True, "The bird is alive", "It blinks, hops when something happens, nods to music and sleeps during Do Not Disturb.")
add(P, "look.bar_bird", "choice", "colour", "The bird on the bar", options=pick(("colour", "In full colour"), ("one", "One colour, like the icons")))
add(P, "look.outfit", "choice", "auto", "It wears", "By itself means headphones while music plays, a party hat on your birthday and at New Year, a red hat in the days before Christmas, and a scarf in winter.", options=pick(("auto", "Whatever fits"), ("none", "Nothing"), ("scarf", "A scarf"), ("bowtie", "A bow tie"), ("glasses", "Glasses"), ("headphones", "Headphones"), ("party", "A party hat"), ("santa", "A red hat"), ("crown", "A crown"), ("flower", "A flower")))

add(P, "look.spin", "bool", False, "A 3D bird that turns around", "Takes the place of the picture on the bar. The turn was drawn ahead of time, so nothing 3D runs on your computer.")
add(P, "look.spin_view", "choice", "whole", "Shows", options=pick(("whole", "The whole bird"), ("close", "Only the head")))
add(P, "look.spin_when", "choice", "always", "It turns", options=pick(("always", "All the time"), ("sometimes", "Once a minute"), ("pointed", "When I point at it")))
add(P, "look.spin_seconds", "int", 8, "Seconds for one turn", min=2, max=30, step=1)
add(P, "look.spin_fps", "int", 12, "Pictures per second", "Fewer uses less power.", min=4, max=30, step=2)
add(P, "look.spin_battery", "bool", False, "Keep turning on battery")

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
add(P, "wallpaper.shuffle", "bool", False, "Slideshow in a random order")
add(P, "wallpaper.transition", "choice", "random", "Changing the picture", options=pick(("random", "Surprise me"), ("wax", "Wax runs down"), ("circle", "Circle"), ("wave", "Wave"), ("wipe", "Wipe"), ("blinds", "Blinds"), ("tiles", "Tiles"), ("fade", "Fade"), ("none", "At once")))
add(P, "wallpaper.transition_ms", "int", 1100, "That takes", "Milliseconds.", min=200, max=4000, step=100)
add(P, "wallpaper.weather", "choice", "none", "Weather", "Falls in front of the picture and behind your windows. The season one uses the date and your latitude. The outside one needs the forecast to be on.", options=pick(("none", "None"), ("season", "Like the season"), ("outside", "Like outside"), ("snow", "Snow"), ("rain", "Rain"), ("leaves", "Leaves"), ("petals", "Petals"), ("fireflies", "Fireflies"), ("stars", "Stars"), ("fireworks", "Fireworks"), ("lanterns", "Lanterns"), ("bubbles", "Bubbles")))
add(P, "wallpaper.weather_amount", "float", 0.5, "How much weather", min=0.1, max=1.0, step=0.1)
add(P, "wallpaper.weather_battery", "bool", False, "Weather on battery too")
add(P, "wallpaper.drift", "float", 0.03, "The picture moves with you", "It slides a little when you change workspace. 0 keeps it still.", min=0.0, max=0.1, step=0.01)
add(P, "wallpaper.dim", "float", 0.0, "Darken the picture", min=0.0, max=0.8, step=0.05)
add(P, "wallpaper.program", "choice", "waxwing", "Drawn by", "awww or swaybg can do it instead, but then there's no weather, and only a simple fade.", options=pick(("waxwing", "Waxwing"), ("other", "awww or swaybg")))

# ---- Bar
P = "Bar"
add(P, "bar.edge", "choice", "top", "Where the bar sits", options=pick(("top", "Top"), ("bottom", "Bottom")))
add(P, "bar.style", "choice", "plain", "Shape", options=pick(("plain", "Plain"), ("islands", "Islands"), ("floating", "Floating")))
add(P, "bar.drips", "bool", False, "Wax drips down from the bar", "Small drops that hang over your windows.")
add(P, "bar.drip", "int", 18, "How far the wax drips", min=6, max=36, step=1)
add(P, "bar.wax", "choice", "accent", "The wax is", options=pick(("accent", "Your accent colour"), ("bar", "The same as the bar")))
add(P, "bar.margin", "int", 6, "Space around it", "For islands and floating.", min=0, max=24, step=1)
add(P, "bar.opacity", "float", 1.0, "Bar opacity", min=0.0, max=1.0, step=0.05)
add(P, "bar.text", "int", 12, "Text size on the bar", min=9, max=20, step=1)
add(P, "bar.spacing", "int", 0, "Extra space between things", min=0, max=20, step=1)
add(P, "bar.height", "int", 34, "Height", min=26, max=64, step=1)
add(P, "bar.auto_hide", "bool", False, "Hide until the pointer reaches the edge")
add(P, "bar.left", "list", ["menu", "workspaces", "window-title"], "Left side", hidden=True)
add(P, "bar.center", "list", ["pins"], "Middle", hidden=True)
add(P, "bar.right", "list", ["media", "weather", "updates", "drives", "system", "tray", "privacy", "status", "clock"], "Right side", hidden=True)
add(P, "bar.monitor", "table", {}, "Changes for one monitor", hidden=True)
add(P, "bar.title_length", "int", 280, "Longest window title", "In pixels.", min=80, max=800, step=20)
add(P, "bar.tray_hidden", "list", [], "Tray icons to tuck away", "Write part of the app's name.")

# ---- Workspaces
P = "Workspaces"
add(P, "workspaces.style", "choice", "candles", "How workspaces look", options=pick(("candles", "Candles"), ("berries", "Berries"), ("numbers", "Numbers"), ("names", "Names"), ("dots", "Dots"), ("icons", "App icons"), ("strip", "Strip map")))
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
add(P, "system.style", "choice", "number", "Shown as", options=pick(("number", "Numbers"), ("graph", "Small graphs"), ("ring", "Rings"), ("jar", "Jars")))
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
add(P, "clock.style", "choice", "roll", "Bar clock", "In words says things like \"ten past four\".", options=pick(("roll", "Rolling numbers"), ("plain", "Plain"), ("two", "Two lines"), ("words", "In words")))
add(P, "clock.hours", "choice", "auto", "Clock", options=pick(("auto", "Same as my language"), ("24", "24 hour"), ("12", "12 hour")))
add(P, "clock.seconds", "bool", False, "Show seconds")
add(P, "calendar.week_numbers", "bool", False, "Week numbers")
add(P, "calendar.first_day", "choice", "auto", "Week starts on", options=pick(("auto", "Same as my language"), ("monday", "Monday"), ("sunday", "Sunday"), ("saturday", "Saturday")))
add(P, "calendar.folder", "text", "~/.local/share/calendars", "Calendar folder", "One folder per calendar, one .ics file per event. Works with khal and vdirsyncer.")
add(P, "calendar.feeds", "list", [], "Calendar links to follow", "Web addresses that end in .ics. Each one is downloaded once an hour from the address you write here.")
add(P, "calendar.remind_minutes", "int", 10, "Remind me this many minutes before", "0 turns reminders off.", min=0, max=120, step=5)
add(P, "calendar.world_clocks", "list", ["Europe/London", "Asia/Seoul"], "World clocks", "Names such as Europe/London.")
add(P, "calendar.birthday", "text", "", "Your birthday", "Month and day, like 04-23.")

# ---- Focus and breaks
P = "Focus and breaks"
add(P, "calendar.focus_minutes", "int", 25, "Focus for", "Minutes. This is how long one candle burns.", min=5, max=120, step=5)
add(P, "focus.rest_minutes", "int", 5, "Then rest for", min=1, max=60, step=1)
add(P, "focus.rounds", "int", 4, "Candles before a long rest", min=1, max=12, step=1)
add(P, "focus.long_rest_minutes", "int", 15, "The long rest", min=5, max=120, step=5)
add(P, "focus.auto", "bool", True, "Keep going by itself", "The rest starts when a candle is burnt, and the next candle after the rest.")
add(P, "focus.quiet", "bool", True, "No notifications while a candle burns")
add(P, "breaks.on", "bool", False, "Remind me to look away", "Something far away, for a few seconds. It waits for videos, games and screen sharing.")
add(P, "breaks.minutes", "int", 20, "Every", "Minutes of using the computer. Time away doesn't count.", min=5, max=120, step=5)
add(P, "breaks.seconds", "int", 20, "For", "Seconds.", min=5, max=120, step=5)
add(P, "breaks.stand_minutes", "int", 60, "Stand up every", "Minutes. 0 is never.", min=0, max=240, step=10)
add(P, "breaks.stand_seconds", "int", 120, "For", "Seconds.", min=30, max=900, step=30)
add(P, "breaks.skip", "bool", True, "I can skip a break")

# ---- To-do list
P = "To-do list"
add(P, "todo.file", "text", "~/.local/share/waxwing/todo.txt", "Where it's saved", "A normal todo.txt file, so other apps can use it too.")
add(P, "todo.remind", "bool", True, "Remind me when something is due")
add(P, "todo.hide_done", "bool", False, "Hide what's done")
add(P, "todo.keep_days", "int", 3, "Throw away what's done after", "Days. 0 keeps it.", min=0, max=90, step=1)

# ---- Forecast
P = "Forecast"
add(P, "weather.on", "bool", False, "Get the forecast", "Goes online. It asks open-meteo.com about the place you choose, rounded to about a kilometre. Nothing else is sent.")
add(P, "weather.place", "text", "", "Place", hidden=True)
add(P, "weather.latitude", "float", 0.0, "Latitude", hidden=True, min=-90, max=90, step=0.01)
add(P, "weather.longitude", "float", 0.0, "Longitude", hidden=True, min=-180, max=180, step=0.01)
add(P, "weather.units", "choice", "auto", "Units", options=pick(("auto", "Same as my language"), ("c", "Celsius, km/h"), ("f", "Fahrenheit, mph")))
add(P, "weather.minutes", "int", 30, "Minutes between looks", min=15, max=360, step=15)
add(P, "weather.rain", "bool", True, "Say when rain or snow is coming", "About an hour before.")

# ---- Automations
P = "Automations"
add(P, "automations", "tables", [], "When this happens, do that", hidden=True)

# ---- Notifications
P = "Notifications"
add(P, "notifications.dnd", "bool", False, "Do Not Disturb")
add(P, "notifications.dnd_from", "text", "", "Quiet from", "Like 22:00. Leave empty for no schedule.")
add(P, "notifications.dnd_to", "text", "", "Quiet until")
add(P, "notifications.dnd_sharing", "bool", True, "Quiet while sharing the screen")
add(P, "notifications.dnd_fullscreen", "bool", True, "Quiet while something is fullscreen")
add(P, "notifications.seconds", "int", 6, "Stay on screen for", "Seconds.", min=2, max=60, step=1)
add(P, "notifications.corner", "choice", "top-right", "Where they show", options=pick(("top-right", "Top right"), ("top-left", "Top left"), ("bottom-right", "Bottom right"), ("bottom-left", "Bottom left")))
add(P, "notifications.width", "int", 360, "Width", min=260, max=640, step=10)
add(P, "notifications.arrive", "choice", "slide", "They arrive with", options=pick(("slide", "A slide"), ("drop", "A drop"), ("pop", "A pop")))
add(P, "notifications.timer", "bool", True, "Show the time left", "A thin line along the bottom that gets shorter.")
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
add(P, "lock.side", "choice", "left", "Where the clock sits", options=pick(("left", "Left"), ("middle", "Middle"), ("right", "Right")))
add(P, "lock.clock_size", "float", 1.0, "Clock size", min=0.6, max=2.0, step=0.1)
add(P, "lock.dim", "float", 0.6, "Darken the picture", min=0.0, max=0.95, step=0.05)
add(P, "lock.weather", "bool", True, "Show the wallpaper's weather")
add(P, "lock.media", "bool", True, "Show what's playing")
add(P, "lock.message", "text", "", "A line of your own", "Like a phone number, in case you lose the laptop.")
add(P, "power.confirm_seconds", "int", 5, "Time to change your mind", "Seconds before a shutdown or restart happens.", min=0, max=30, step=1)
add(P, "battery.tell_full", "int", 0, "Say when the battery reaches", "Percent. Unplugging at 80 is kinder to the battery. 0 is never.", min=0, max=100, step=5)

# ---- Night light
P = "Night light"
add(P, "nightlight.on", "bool", False, "Night light")
add(P, "nightlight.temperature", "int", 4000, "Warmth", "Lower is more orange.", min=2000, max=6000, step=100)
add(P, "nightlight.follow_sun", "bool", False, "Only after dark")

# ---- Windows
P = "Windows"
add(P, "windows.gaps", "int", 10, "Space between windows", min=0, max=64, step=1)
add(P, "windows.border", "int", 2, "Border width", min=0, max=12, step=1)
add(P, "windows.border_style", "choice", "two", "Border colour", options=pick(("two", "Fades between two"), ("one", "One colour")))
add(P, "windows.border_angle", "int", 135, "Which way it fades", "In degrees.", min=0, max=360, step=15)
add(P, "windows.radius", "int", 12, "Corner radius", min=0, max=24, step=1)
add(P, "windows.shadow", "bool", True, "Shadows")
add(P, "windows.shadow_size", "int", 24, "Shadow size", min=4, max=80, step=2)
add(P, "windows.fade_others", "float", 1.0, "Windows you aren't using", "Lower makes them see-through.", min=0.5, max=1.0, step=0.05)
add(P, "windows.titlebars", "bool", False, "Let apps draw their own title bars")
add(P, "windows.default_width", "float", 0.5, "New windows take", "1 is the whole screen.", min=0.2, max=1.0, step=0.05)
add(P, "windows.center", "choice", "never", "Centre the focused column", options=pick(("never", "Never"), ("on-overflow", "When it doesn't fit"), ("always", "Always")))
add(P, "windows.center_single", "bool", True, "Centre a window that's alone")
add(P, "windows.outer_gap", "int", 0, "Extra space at the screen edge", "Below 0 puts windows closer to the edge.", min=-32, max=128, step=2)
add(P, "windows.tabs_side", "choice", "left", "Tabs sit on the", options=pick(("left", "Left"), ("right", "Right"), ("top", "Top"), ("bottom", "Bottom")))
add(P, "windows.overview_zoom", "float", 0.5, "Size in the overview", min=0.2, max=0.75, step=0.05)
add(P, "windows.back_and_forth", "bool", False, "The same workspace shortcut again goes back")
add(P, "windows.empty_above", "bool", False, "Keep an empty workspace above too")
add(P, "windows.focus_follows_mouse", "bool", False, "Focus follows the pointer")
add(P, "windows.pointer_follows", "bool", False, "The pointer follows the focus")
add(P, "windows.tap_super", "bool", True, "Tap Super for the overview", "Needs niri 26.12.")
add(P, "windows.hot_corner", "bool", True, "Top left corner opens the overview")
add(P, "windows.video_follows", "bool", True, "Little videos follow you", "Picture-in-picture stays on screen when you switch workspaces.")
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
add(P, "input.touchpad_scroll", "choice", "two-finger", "Touchpad scrolling", options=pick(("two-finger", "Two fingers"), ("edge", "The edge"), ("on-button-down", "While a button is held"), ("no-scroll", "Off")))
add(P, "input.scroll_speed", "float", 1.0, "Touchpad scroll speed", min=0.2, max=3.0, step=0.1)
add(P, "input.tap_drag", "bool", True, "Tap and hold to drag")
add(P, "input.while_typing", "bool", True, "Touchpad off while typing")
add(P, "input.with_mouse", "bool", True, "Touchpad on while a mouse is plugged in")
add(P, "input.mouse_flat", "bool", False, "No mouse acceleration", "The pointer moves the same however fast you move. Good for games.")
add(P, "input.mouse_natural", "bool", False, "Natural scrolling with the mouse")
add(P, "input.left_handed", "bool", False, "Swap the mouse buttons")
add(P, "input.middle_click", "bool", False, "Left and right together is a middle click")
add(P, "input.numlock", "bool", True, "Num Lock on at the start")
add(P, "input.hide_typing", "bool", False, "Hide the pointer while typing")
add(P, "input.hide_seconds", "int", 0, "Hide the pointer after", "Seconds without moving. 0 is never.", min=0, max=60, step=1)

# ---- Launcher
P = "Launcher"
add(P, "launcher.files", "bool", True, "Search files")
add(P, "launcher.file_folders", "list", ["~"], "Folders to search")
add(P, "launcher.max_results", "int", 9, "Results shown", min=4, max=20, step=1)
add(P, "launcher.width", "int", 620, "Width", min=420, max=1000, step=20)
add(P, "launcher.place", "choice", "upper", "Where it opens", options=pick(("top", "Top"), ("upper", "A bit above the middle"), ("middle", "Middle"), ("bottom", "Bottom")))
add(P, "launcher.terminal", "text", "", "Terminal", "Leave empty to use the first one found.")
add(P, "launcher.web", "tables", [{"key": "w", "name": "Wikipedia", "url": "https://en.wikipedia.org/w/index.php?search=%s"}], "Web searches", hidden=True)

# ---- Clipboard
P = "Clipboard"
add(P, "clipboard.on", "bool", True, "Remember what I copy")
add(P, "clipboard.keep", "int", 100, "How many to remember", min=10, max=1000, step=10)
add(P, "clipboard.clear_days", "int", 7, "Forget after", "Days. 0 is never. Pinned ones stay.", min=0, max=365, step=1)
add(P, "clipboard.images", "bool", True, "Remember pictures too")

# ---- Screenshots and recording
P = "Capture"
add(P, "capture.folder", "text", "~/Videos", "Where recordings go")
add(P, "capture.sound", "bool", False, "Record the sound too")
add(P, "capture.languages", "text", "eng", "Languages for reading text", "tesseract's names, joined with +, like eng+deu.")

# ---- The small displays for volume and brightness, and sounds
P = "Pop-ups and sounds"
add(P, "osd.style", "choice", "candle", "Volume and brightness look like", options=pick(("candle", "A candle"), ("line", "A line"), ("number", "A big number")))
add(P, "osd.place", "choice", "bottom", "Where they show", options=pick(("bottom", "Bottom"), ("top", "Top"), ("left", "Left"), ("right", "Right"), ("middle", "Middle")))
add(P, "osd.ms", "int", 1200, "For how long", "Milliseconds.", min=400, max=5000, step=100)
add(P, "sounds.on", "bool", False, "Small sounds", "For notifications, screenshots, timers and plugging things in. They were made for Waxwing.")
add(P, "sounds.volume", "float", 0.5, "How loud", min=0.1, max=1.0, step=0.1)
add(P, "sounds.notifications", "bool", True, "Notifications")
add(P, "sounds.volume_keys", "bool", False, "The volume keys")
add(P, "sounds.power", "bool", True, "Plugging in and unplugging")

# ---- Dancing bars
P = "Dancing bars"
add(P, "music.style", "choice", "bars", "They look like", options=pick(("bars", "Bars"), ("mirror", "Bars both ways"), ("dots", "Dots"), ("wave", "A wave"), ("candles", "Candles")))
add(P, "music.bars", "int", 14, "How many on the bar", min=4, max=40, step=2)
add(P, "music.desktop_bars", "int", 32, "How many on the desktop", min=8, max=80, step=4)
add(P, "music.gain", "float", 1.0, "How wild", min=0.4, max=2.5, step=0.1)
add(P, "music.battery", "bool", False, "On battery too")

# ---- Extras
P = "Extras"
add(P, "updates.check", "bool", False, "Look for updates", "Goes online. It only tells you, and never installs anything by itself.")
add(P, "updates.hours", "int", 6, "Hours between looks", min=1, max=168, step=1)
add(P, "screentime.on", "bool", False, "Count screen time", "How long you use each app. Stays on this computer, and gets deleted after 60 days.")
add(P, "drives.tell", "bool", True, "Say when a drive is plugged in")
add(P, "desktop.widgets", "tables", [], "Things on the desktop", hidden=True)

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
