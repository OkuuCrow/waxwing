# Every setting

These all go in `~/.config/waxwing/waxwing.toml`. The part before the dot is the `[section]`.
You can also use `waxwing get bar.height`, `waxwing set bar.height 40` and `waxwing reset bar.height`.

This page is made by `tools/make_schema.py`.

## Look

| Setting | Default | What it does |
|---|---|---|
| `look.font` | `"Atkinson Hyperlegible Next"` | Interface font |
| `look.mono_font` | `"Atkinson Hyperlegible Mono"` | Font for changing numbers |
| `look.text_scale` | `1.0` | Text size. Makes all text bigger or smaller. |
| `look.motion` | `"normal"` | Animations One of: `normal`, `reduced`, `off`. |
| `look.blur` | `false` | Blur behind panels. Uses more GPU power. Needs niri 26.04 or newer. |
| `look.panel_opacity` | `1.0` | Panel opacity |
| `look.big_targets` | `false` | Larger buttons. Makes everything you click bigger. |
| `look.icon_theme` | `""` | App icon theme. Leave empty to use the system one. |
| `look.cursor_theme` | `""` | Cursor theme. Leave empty to use the system one. |
| `look.cursor_size` | `24` | Cursor size |

## Colour

| Setting | Default | What it does |
|---|---|---|
| `colour.source` | `"wallpaper"` | Colours come from One of: `wallpaper`, `picked`, `palette`. |
| `colour.picked` | `"#c8515f"` | Picked colour |
| `colour.palette` | `"waxwing"` | Ready-made palette |
| `colour.swatch` | `0` | Which wallpaper colour. 0 is the best match. 1 to 4 are other colours found in the picture. |
| `colour.pinned` | `false` | Keep these colours. Changing the wallpaper won't change the colours. |
| `colour.strength` | `0.6` | Strength. From nearly grey to very vivid. |
| `colour.high_contrast` | `false` | Higher contrast |
| `colour.mode` | `"dark"` | Light or dark One of: `dark`, `light`, `sunset`. |
| `colour.sunrise` | `"07:00"` | Light starts at. Used by "Follow the sun" when no location is set. |
| `colour.sunset` | `"18:30"` | Dark starts at |
| `colour.latitude` | `0.0` | Latitude. Set both to work out real sunrise and sunset. Stays on this computer. |
| `colour.longitude` | `0.0` | Longitude |
| `colour.apps` | `["niri", "gtk", "qt"]` | Apps that get these colours. See the App colours page. |

## Wallpaper

| Setting | Default | What it does |
|---|---|---|
| `wallpaper.path` | `""` | Current wallpaper |
| `wallpaper.light_path` | `""` | Wallpaper for light mode. Leave empty to use the same one. |
| `wallpaper.folders` | `["~/Pictures/Wallpapers", "~/Pictures"]` | Folders to look in |
| `wallpaper.fill` | `"fill"` | How it fits One of: `fill`, `fit`, `center`, `tile`, `stretch`. |
| `wallpaper.slideshow` | `false` | Slideshow |
| `wallpaper.slideshow_minutes` | `30` | Minutes per picture |
| `wallpaper.monitors` | `{}` | Different picture per monitor |

## Bar

| Setting | Default | What it does |
|---|---|---|
| `bar.edge` | `"top"` | Where the bar sits One of: `top`, `bottom`. |
| `bar.height` | `34` | Height |
| `bar.auto_hide` | `false` | Hide until the pointer reaches the edge |
| `bar.left` | `["menu", "workspaces", "window-title"]` | Left side |
| `bar.center` | `["pins"]` | Middle |
| `bar.right` | `["media", "system", "tray", "privacy", "status", "clock"]` | Right side |
| `bar.monitor` | `{}` | Changes for one monitor |
| `bar.title_length` | `280` | Longest window title. In pixels. |
| `bar.tray_hidden` | `[]` | Tray icons to tuck away. Write part of the app's name. |

## Workspaces

| Setting | Default | What it does |
|---|---|---|
| `workspaces.style` | `"candles"` | How workspaces look One of: `candles`, `numbers`, `names`, `dots`, `icons`, `strip`. |
| `workspaces.show_others` | `false` | Show other monitors' workspaces |
| `workspaces.scroll` | `true` | Scroll on the bar to switch |

## Pinned apps

| Setting | Default | What it does |
|---|---|---|
| `pins.apps` | `["firefox", "org.mozilla.firefox", "org.gnome.Nautilus", "org.kde.dolphin", "thunar", "foot", "Alacritty", "kitty"]` | Pinned apps. Apps that aren't installed are skipped. Drag them on the bar to reorder. |
| `pins.icon_size` | `20` | Icon size |
| `pins.show_running` | `true` | Also show running apps that aren't pinned |

## System readings

| Setting | Default | What it does |
|---|---|---|
| `system.show` | `["cpu", "gpu", "ram"]` | Show on the bar. cpu, gpu, ram, disk, net |
| `system.style` | `"number"` | Shown as One of: `number`, `graph`. |
| `system.only_when_high` | `false` | Hide until something is high |
| `system.temperature` | `"c"` | Temperature in One of: `c`, `f`. |
| `system.interval` | `2` | Seconds between readings |
| `system.warn_use` | `90` | Warn above this much use. Percent. |
| `system.warn_cpu` | `85` | Warn above this CPU temperature. Always in Celsius. |
| `system.warn_gpu` | `83` | Warn above this GPU temperature |
| `system.warn_ram` | `80` | Warn above this RAM temperature |

## Date and calendar

| Setting | Default | What it does |
|---|---|---|
| `clock.format` | `""` | Bar format. Leave empty for your language's normal format. Example: ddd d MMM  HH:mm |
| `clock.hours` | `"auto"` | Clock One of: `auto`, `24`, `12`. |
| `clock.seconds` | `false` | Show seconds |
| `calendar.week_numbers` | `false` | Week numbers |
| `calendar.first_day` | `"auto"` | Week starts on One of: `auto`, `monday`, `sunday`, `saturday`. |
| `calendar.folder` | `"~/.local/share/calendars"` | Calendar folder. One folder per calendar, one .ics file per event. Works with khal and vdirsyncer. |
| `calendar.feeds` | `[]` | Calendar links to follow. Web addresses that end in .ics. Each one is downloaded once an hour from the address you write here. |
| `calendar.remind_minutes` | `10` | Remind me this many minutes before. 0 turns reminders off. |
| `calendar.world_clocks` | `["Europe/London", "Asia/Seoul"]` | World clocks. Names such as Europe/London. |
| `calendar.birthday` | `""` | Your birthday. Month and day, like 04-23. |
| `calendar.focus_minutes` | `25` | Focus timer length |

## Notifications

| Setting | Default | What it does |
|---|---|---|
| `notifications.dnd` | `false` | Do Not Disturb |
| `notifications.dnd_from` | `""` | Quiet from. Like 22:00. Leave empty for no schedule. |
| `notifications.dnd_to` | `""` | Quiet until |
| `notifications.dnd_sharing` | `true` | Quiet while sharing the screen |
| `notifications.dnd_fullscreen` | `true` | Quiet while something is fullscreen |
| `notifications.seconds` | `6` | Stay on screen for. Seconds. |
| `notifications.corner` | `"top-right"` | Where they show One of: `top-right`, `top-left`, `bottom-right`, `bottom-left`. |
| `notifications.keep` | `100` | How many to remember |
| `notifications.never` | `[]` | Apps that never notify |
| `notifications.quiet` | `[]` | Apps that go straight to history |

## Lock and power

| Setting | Default | What it does |
|---|---|---|
| `lock.minutes` | `10` | Lock after. Minutes without input. 0 is never. |
| `lock.screen_off_minutes` | `12` | Turn the screen off after |
| `lock.sleep_minutes` | `0` | Sleep after |
| `lock.battery_minutes` | `5` | Lock after, on battery |
| `lock.battery_screen_off_minutes` | `6` | Turn the screen off after, on battery |
| `lock.battery_sleep_minutes` | `15` | Sleep after, on battery |
| `lock.before_sleep` | `true` | Lock before sleeping |
| `lock.show_notifications` | `"count"` | Notifications on the lock screen One of: `none`, `count`. |
| `lock.fingerprint` | `false` | Also accept a fingerprint. Needs fprintd and an enrolled finger. |
| `lock.on_lid_close` | `true` | Lock when the lid closes |
| `power.confirm_seconds` | `5` | Time to change your mind. Seconds before a shutdown or restart happens. |

## Night light

| Setting | Default | What it does |
|---|---|---|
| `nightlight.on` | `false` | Night light |
| `nightlight.temperature` | `4000` | Warmth. Lower is more orange. |
| `nightlight.follow_sun` | `false` | Only after dark |

## Windows

| Setting | Default | What it does |
|---|---|---|
| `windows.gaps` | `10` | Space between windows |
| `windows.border` | `2` | Border width |
| `windows.radius` | `8` | Corner radius |
| `windows.shadow` | `false` | Shadows |
| `windows.titlebars` | `false` | Let apps draw their own title bars |
| `windows.default_width` | `0.5` | New windows take. 1 is the whole screen. |
| `windows.center` | `"never"` | Centre the focused column One of: `never`, `on-overflow`, `always`. |
| `windows.focus_follows_mouse` | `false` | Focus follows the pointer |
| `windows.tap_super` | `true` | Tap Super for the overview. Needs niri 26.12. |
| `windows.hot_corner` | `true` | Top left corner opens the overview |
| `windows.rules` | `[]` | Rules |
| `windows.shortcuts` | `[]` | Your own shortcuts |

## Keyboard and touchpad

| Setting | Default | What it does |
|---|---|---|
| `input.layouts` | `""` | Keyboard layouts. Like us,ru. Leave empty to use the system's. |
| `input.options` | `""` | Keyboard options. XKB options, like compose:ralt,ctrl:nocaps |
| `input.repeat_delay` | `600` | Wait before repeating. Milliseconds. |
| `input.repeat_rate` | `25` | Repeat speed. Characters per second. |
| `input.tap` | `true` | Tap to click |
| `input.natural_scroll` | `true` | Natural scrolling on the touchpad |
| `input.pointer_speed` | `0.0` | Pointer speed |

## Launcher

| Setting | Default | What it does |
|---|---|---|
| `launcher.files` | `true` | Search files |
| `launcher.file_folders` | `["~"]` | Folders to search |
| `launcher.max_results` | `9` | Results shown |
| `launcher.terminal` | `""` | Terminal. Leave empty to use the first one found. |
| `launcher.web` | `[{"key": "w", "name": "Wikipedia", "url": "https://en.wikipedia.org/w/index.php?search=%s"}]` | Web searches |

## Clipboard

| Setting | Default | What it does |
|---|---|---|
| `clipboard.on` | `true` | Remember what I copy |
| `clipboard.keep` | `100` | How many to remember |
| `clipboard.clear_days` | `7` | Forget after. Days. 0 is never. Pinned ones stay. |
| `clipboard.images` | `true` | Remember pictures too |

## Advanced

| Setting | Default | What it does |
|---|---|---|
| `hooks` | `[]` | Run a command when something happens |
| `plugins.enabled` | `[]` | Plugins that are on |
| `widgets.script` | `[]` | Script widgets |
| `displays.saved` | `[]` | Saved monitor setups |
| `tokens` | `{}` | Design token changes |
| `firstrun.done` | `false` | First run finished |
