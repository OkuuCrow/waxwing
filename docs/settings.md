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
| `look.lively` | `"lively"` | How much colour. Quiet only colours what's switched on. Lively colours icons, tiles and headings too. One of: `quiet`, `some`, `lively`. |
| `look.corners` | `16` | Panel corners. 0 is square. |
| `look.shadow` | `true` | Shadows under panels |
| `look.outline` | `false` | A thin line around panels |
| `look.blur` | `false` | Blur behind panels. Uses more GPU power. Needs niri 26.04 or newer. |
| `look.panel_opacity` | `1.0` | Panel opacity |
| `look.big_targets` | `false` | Larger buttons. Makes everything you click bigger. |

## Cursors

| Setting | Default | What it does |
|---|---|---|
| `look.cursor_theme` | `"Waxwing"` | Cursor theme. Leave empty to use the system one. |
| `look.cursor_size` | `24` | Cursor size |

## App icons

| Setting | Default | What it does |
|---|---|---|
| `look.icon_theme` | `""` | App icon theme. Leave empty to use the system one. |

## Animations

| Setting | Default | What it does |
|---|---|---|
| `look.motion` | `"playful"` | Animations. Playful things bounce a little. Reduced is short and has no bouncing. One of: `playful`, `normal`, `reduced`, `off`. |
| `look.speed` | `1.0` | Speed. 2 is twice as fast. |
| `windows.open_effect` | `"pop"` | Windows open with. Surprise me picks another one every hour. One of: `grow`, `pop`, `feather`, `wax`, `flame`, `ripple`, `tiles`, `curtain`, `swirl`, `random`. |
| `windows.close_effect` | `"pop"` | Windows close with One of: `grow`, `pop`, `feather`, `wax`, `flame`, `ripple`, `tiles`, `curtain`, `swirl`, `random`. |
| `look.flames` | `"still"` | Flames. On the workspace candles, the volume, the lock screen and the bird. Moving ones flicker, smoke and make sparks. One of: `moving`, `still`, `none`. |
| `workspaces.fly` | `true` | The flame flies to the next candle |
| `look.loose` | `false` | Loose feathers and sparks on the bird |
| `pins.magnify` | `true` | Pinned apps grow under the pointer |

## The bird

| Setting | Default | What it does |
|---|---|---|
| `look.bird` | `true` | The bird is alive. It blinks, hops when something happens, nods to music and sleeps during Do Not Disturb. |
| `look.bar_bird` | `"colour"` | The bird on the bar One of: `colour`, `one`. |
| `look.outfit` | `"auto"` | It wears. By itself means headphones while music plays, a party hat on your birthday and at New Year, a red hat in the days before Christmas, and a scarf in winter. One of: `auto`, `none`, `scarf`, `bowtie`, `glasses`, `headphones`, `party`, `santa`, `crown`, `flower`. |
| `look.spin` | `false` | A 3D bird that turns around. Takes the place of the picture on the bar. The turn was drawn ahead of time, so nothing 3D runs on your computer. |
| `look.spin_view` | `"whole"` | Shows One of: `whole`, `close`. |
| `look.spin_when` | `"always"` | It turns One of: `always`, `sometimes`, `pointed`. |
| `look.spin_seconds` | `8` | Seconds for one turn |
| `look.spin_fps` | `12` | Pictures per second. Fewer uses less power. |
| `look.spin_battery` | `false` | Keep turning on battery |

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
| `wallpaper.shuffle` | `false` | Slideshow in a random order |
| `wallpaper.transition` | `"random"` | Changing the picture One of: `random`, `wax`, `circle`, `wave`, `wipe`, `blinds`, `tiles`, `fade`, `none`. |
| `wallpaper.transition_ms` | `1100` | That takes. Milliseconds. |
| `wallpaper.weather` | `"none"` | Weather. Falls in front of the picture and behind your windows. The season one uses the date and your latitude. The outside one needs the forecast to be on. One of: `none`, `season`, `outside`, `snow`, `rain`, `leaves`, `petals`, `fireflies`, `stars`, `fireworks`, `lanterns`, `bubbles`. |
| `wallpaper.weather_amount` | `0.5` | How much weather |
| `wallpaper.weather_battery` | `false` | Weather on battery too |
| `wallpaper.drift` | `0.03` | The picture moves with you. It slides a little when you change workspace. 0 keeps it still. |
| `wallpaper.dim` | `0.0` | Darken the picture |
| `wallpaper.program` | `"waxwing"` | Drawn by. awww or swaybg can do it instead, but then there's no weather, and only a simple fade. One of: `waxwing`, `other`. |

## Bar

| Setting | Default | What it does |
|---|---|---|
| `bar.edge` | `"top"` | Where the bar sits One of: `top`, `bottom`. |
| `bar.style` | `"plain"` | Shape One of: `plain`, `islands`, `floating`. |
| `bar.drips` | `false` | Wax drips down from the bar. Small drops that hang over your windows. |
| `bar.drip` | `18` | How far the wax drips |
| `bar.wax` | `"accent"` | The wax is One of: `accent`, `bar`. |
| `bar.margin` | `6` | Space around it. For islands and floating. |
| `bar.opacity` | `1.0` | Bar opacity |
| `bar.text` | `12` | Text size on the bar |
| `bar.spacing` | `0` | Extra space between things |
| `bar.height` | `34` | Height |
| `bar.auto_hide` | `false` | Hide until the pointer reaches the edge |
| `bar.left` | `["menu", "workspaces", "window-title"]` | Left side |
| `bar.center` | `["pins"]` | Middle |
| `bar.right` | `["media", "weather", "updates", "drives", "system", "tray", "privacy", "status", "clock"]` | Right side |
| `bar.monitor` | `{}` | Changes for one monitor |
| `bar.title_length` | `280` | Longest window title. In pixels. |
| `bar.tray_hidden` | `[]` | Tray icons to tuck away. Write part of the app's name. |

## Workspaces

| Setting | Default | What it does |
|---|---|---|
| `workspaces.style` | `"candles"` | How workspaces look One of: `candles`, `berries`, `numbers`, `names`, `dots`, `icons`, `strip`. |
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
| `system.style` | `"number"` | Shown as One of: `number`, `graph`, `ring`, `jar`. |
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
| `clock.style` | `"roll"` | Bar clock. In words says things like "ten past four". One of: `roll`, `plain`, `two`, `words`. |
| `clock.hours` | `"auto"` | Clock One of: `auto`, `24`, `12`. |
| `clock.seconds` | `false` | Show seconds |
| `calendar.week_numbers` | `false` | Week numbers |
| `calendar.first_day` | `"auto"` | Week starts on One of: `auto`, `monday`, `sunday`, `saturday`. |
| `calendar.folder` | `"~/.local/share/calendars"` | Calendar folder. One folder per calendar, one .ics file per event. Works with khal and vdirsyncer. |
| `calendar.feeds` | `[]` | Calendar links to follow. Web addresses that end in .ics. Each one is downloaded once an hour from the address you write here. |
| `calendar.remind_minutes` | `10` | Remind me this many minutes before. 0 turns reminders off. |
| `calendar.world_clocks` | `["Europe/London", "Asia/Seoul"]` | World clocks. Names such as Europe/London. |
| `calendar.birthday` | `""` | Your birthday. Month and day, like 04-23. |

## Focus and breaks

| Setting | Default | What it does |
|---|---|---|
| `calendar.focus_minutes` | `25` | Focus for. Minutes. This is how long one candle burns. |
| `focus.rest_minutes` | `5` | Then rest for |
| `focus.rounds` | `4` | Candles before a long rest |
| `focus.long_rest_minutes` | `15` | The long rest |
| `focus.auto` | `true` | Keep going by itself. The rest starts when a candle is burnt, and the next candle after the rest. |
| `focus.quiet` | `true` | No notifications while a candle burns |
| `breaks.on` | `false` | Remind me to look away. Something far away, for a few seconds. It waits for videos, games and screen sharing. |
| `breaks.minutes` | `20` | Every. Minutes of using the computer. Time away doesn't count. |
| `breaks.seconds` | `20` | For. Seconds. |
| `breaks.stand_minutes` | `60` | Stand up every. Minutes. 0 is never. |
| `breaks.stand_seconds` | `120` | For. Seconds. |
| `breaks.skip` | `true` | I can skip a break |

## To-do list

| Setting | Default | What it does |
|---|---|---|
| `todo.file` | `"~/.local/share/waxwing/todo.txt"` | Where it's saved. A normal todo.txt file, so other apps can use it too. |
| `todo.remind` | `true` | Remind me when something is due |
| `todo.hide_done` | `false` | Hide what's done |
| `todo.keep_days` | `3` | Throw away what's done after. Days. 0 keeps it. |

## Forecast

| Setting | Default | What it does |
|---|---|---|
| `weather.on` | `false` | Get the forecast. Goes online. It asks open-meteo.com about the place you choose, rounded to about a kilometre. Nothing else is sent. |
| `weather.place` | `""` | Place |
| `weather.latitude` | `0.0` | Latitude |
| `weather.longitude` | `0.0` | Longitude |
| `weather.units` | `"auto"` | Units One of: `auto`, `c`, `f`. |
| `weather.minutes` | `30` | Minutes between looks |
| `weather.rain` | `true` | Say when rain or snow is coming. About an hour before. |

## Automations

| Setting | Default | What it does |
|---|---|---|
| `automations` | `[]` | When this happens, do that |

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
| `notifications.width` | `360` | Width |
| `notifications.arrive` | `"slide"` | They arrive with One of: `slide`, `drop`, `pop`. |
| `notifications.timer` | `true` | Show the time left. A thin line along the bottom that gets shorter. |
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
| `lock.side` | `"left"` | Where the clock sits One of: `left`, `middle`, `right`. |
| `lock.clock_size` | `1.0` | Clock size |
| `lock.dim` | `0.6` | Darken the picture |
| `lock.weather` | `true` | Show the wallpaper's weather |
| `lock.media` | `true` | Show what's playing |
| `lock.message` | `""` | A line of your own. Like a phone number, in case you lose the laptop. |
| `power.confirm_seconds` | `5` | Time to change your mind. Seconds before a shutdown or restart happens. |
| `battery.tell_full` | `0` | Say when the battery reaches. Percent. Unplugging at 80 is kinder to the battery. 0 is never. |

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
| `windows.border_style` | `"two"` | Border colour One of: `two`, `one`. |
| `windows.border_angle` | `135` | Which way it fades. In degrees. |
| `windows.radius` | `12` | Corner radius |
| `windows.shadow` | `true` | Shadows |
| `windows.shadow_size` | `24` | Shadow size |
| `windows.fade_others` | `1.0` | Windows you aren't using. Lower makes them see-through. |
| `windows.titlebars` | `false` | Let apps draw their own title bars |
| `windows.default_width` | `0.5` | New windows take. 1 is the whole screen. |
| `windows.center` | `"never"` | Centre the focused column One of: `never`, `on-overflow`, `always`. |
| `windows.center_single` | `true` | Centre a window that's alone |
| `windows.outer_gap` | `0` | Extra space at the screen edge. Below 0 puts windows closer to the edge. |
| `windows.tabs_side` | `"left"` | Tabs sit on the One of: `left`, `right`, `top`, `bottom`. |
| `windows.overview_zoom` | `0.5` | Size in the overview |
| `windows.back_and_forth` | `false` | The same workspace shortcut again goes back |
| `windows.empty_above` | `false` | Keep an empty workspace above too |
| `windows.focus_follows_mouse` | `false` | Focus follows the pointer |
| `windows.pointer_follows` | `false` | The pointer follows the focus |
| `windows.tap_super` | `true` | Tap Super for the overview. Needs niri 26.12. |
| `windows.hot_corner` | `true` | Top left corner opens the overview |
| `windows.video_follows` | `true` | Little videos follow you. Picture-in-picture stays on screen when you switch workspaces. |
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
| `input.touchpad_scroll` | `"two-finger"` | Touchpad scrolling One of: `two-finger`, `edge`, `on-button-down`, `no-scroll`. |
| `input.scroll_speed` | `1.0` | Touchpad scroll speed |
| `input.tap_drag` | `true` | Tap and hold to drag |
| `input.while_typing` | `true` | Touchpad off while typing |
| `input.with_mouse` | `true` | Touchpad on while a mouse is plugged in |
| `input.mouse_flat` | `false` | No mouse acceleration. The pointer moves the same however fast you move. Good for games. |
| `input.mouse_natural` | `false` | Natural scrolling with the mouse |
| `input.left_handed` | `false` | Swap the mouse buttons |
| `input.middle_click` | `false` | Left and right together is a middle click |
| `input.numlock` | `true` | Num Lock on at the start |
| `input.hide_typing` | `false` | Hide the pointer while typing |
| `input.hide_seconds` | `0` | Hide the pointer after. Seconds without moving. 0 is never. |

## Launcher

| Setting | Default | What it does |
|---|---|---|
| `launcher.files` | `true` | Search files |
| `launcher.file_folders` | `["~"]` | Folders to search |
| `launcher.max_results` | `9` | Results shown |
| `launcher.width` | `620` | Width |
| `launcher.place` | `"upper"` | Where it opens One of: `top`, `upper`, `middle`, `bottom`. |
| `launcher.terminal` | `""` | Terminal. Leave empty to use the first one found. |
| `launcher.web` | `[{"key": "w", "name": "Wikipedia", "url": "https://en.wikipedia.org/w/index.php?search=%s"}]` | Web searches |

## Clipboard

| Setting | Default | What it does |
|---|---|---|
| `clipboard.on` | `true` | Remember what I copy |
| `clipboard.keep` | `100` | How many to remember |
| `clipboard.clear_days` | `7` | Forget after. Days. 0 is never. Pinned ones stay. |
| `clipboard.images` | `true` | Remember pictures too |

## Capture

| Setting | Default | What it does |
|---|---|---|
| `capture.folder` | `"~/Videos"` | Where recordings go |
| `capture.sound` | `false` | Record the sound too |
| `capture.languages` | `"eng"` | Languages for reading text. tesseract's names, joined with +, like eng+deu. |

## Pop-ups and sounds

| Setting | Default | What it does |
|---|---|---|
| `osd.style` | `"candle"` | Volume and brightness look like One of: `candle`, `line`, `number`. |
| `osd.place` | `"bottom"` | Where they show One of: `bottom`, `top`, `left`, `right`, `middle`. |
| `osd.ms` | `1200` | For how long. Milliseconds. |
| `sounds.on` | `false` | Small sounds. For notifications, screenshots, timers and plugging things in. They were made for Waxwing. |
| `sounds.volume` | `0.5` | How loud |
| `sounds.notifications` | `true` | Notifications |
| `sounds.volume_keys` | `false` | The volume keys |
| `sounds.power` | `true` | Plugging in and unplugging |

## Dancing bars

| Setting | Default | What it does |
|---|---|---|
| `music.style` | `"bars"` | They look like One of: `bars`, `mirror`, `dots`, `wave`, `candles`. |
| `music.bars` | `14` | How many on the bar |
| `music.desktop_bars` | `32` | How many on the desktop |
| `music.gain` | `1.0` | How wild |
| `music.battery` | `false` | On battery too |

## Extras

| Setting | Default | What it does |
|---|---|---|
| `updates.check` | `false` | Look for updates. Goes online. It only tells you, and never installs anything by itself. |
| `updates.hours` | `6` | Hours between looks |
| `screentime.on` | `false` | Count screen time. How long you use each app. Stays on this computer, and gets deleted after 60 days. |
| `drives.tell` | `true` | Say when a drive is plugged in |
| `desktop.widgets` | `[]` | Things on the desktop |

## Advanced

| Setting | Default | What it does |
|---|---|---|
| `hooks` | `[]` | Run a command when something happens |
| `plugins.enabled` | `[]` | Plugins that are on |
| `widgets.script` | `[]` | Script widgets |
| `displays.saved` | `[]` | Saved monitor setups |
| `tokens` | `{}` | Design token changes |
| `firstrun.done` | `false` | First run finished |
