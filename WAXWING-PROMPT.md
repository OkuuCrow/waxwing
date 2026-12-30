# Build prompt: Waxwing, a desktop environment on niri

You are building **Waxwing**, a complete daily-driver Linux desktop on top of the niri compositor. niri does window management. You build everything else: the bar, launcher, notifications, lock screen, settings, wallpaper colours, and the packages that put it on people's machines.

Read all of this before writing code. Sections 1 to 4 are rules. Sections 5 to 9 describe what to build. Section 10 is the order to build it in, with stop points. When two parts disagree, the earlier section wins.

**The name.** A waxwing is a small crested songbird with red, wax-like tips on its wing feathers. niri's logo is a candle flame, so: wax. The logo files are in `assets/logo/`. If the name turns out to be taken when you search package repositories, tell me before changing it.

---

## 1. What I asked for

These are requirements. Everything else in this document is there to support them.

1. Runs on Debian, Arch, Fedora and openSUSE, plus as many other niri-capable distros as is practical.
2. Feels modern and feels like people made it. Not like generated output.
3. A bar across the top that has:
   - the date, which opens into a full calendar
   - CPU, GPU and RAM usage, with temperatures
   - a small area for pinned apps
   - virtual desktop switching
4. Colours for the whole environment follow the wallpaper.
5. As customizable as possible.
6. As many genuinely useful quality-of-life features as it can carry without falling over.

**My machines, so test for these first:** a desktop with a Ryzen 5 7600 and an NVIDIA RTX 4060 running openSUSE, and a ThinkPad T14 Gen 2i (Intel graphics, 16 GB RAM, battery).

---

## 2. Facts checked on 30 December 2026

These were checked against source code, project pages and news reports. Cells that say "check" were not confirmed. Trust them over your training data, and re-check anything that touches a version number before you depend on it.

**niri**
- 26.12 was released on 29 December 2026. The repo moved to `github.com/niri-wm/niri`. Target 26.12; support 26.04 as the minimum by checking the version at startup and hiding features that need the newer one.
- 26.04 added background blur (`ext-background-effect`), optional includes, `load-config-file` over IPC, and screencast info over IPC.
- 26.12 added press and release binds (so tapping Super alone can open the overview without breaking Super shortcuts), app-registered global shortcuts, `move-window-to-new-workspace-below/above`, `focus-panel-next/previous`, `focus-on-type-in-overview` for launchers, `variable-refresh-rate "fullscreen-only"`, and a filtered `wayland-N-restricted` socket for sandboxing.
- IPC is a Unix socket at `$NIRI_SOCKET`, one JSON object per line. The event stream sends full state first, then updates, so **never poll it**. New fields and variants appear over time; ignore ones you don't know.
- Window layout data includes `pos_in_scrolling_layout` (column, row) and `tile_size`. `tile_pos_in_workspace_view` is only filled in for tiles near the visible part of the strip and is null for the rest. Handle null.
- The `niri-ipc` crate is GPL-3.0-or-later and is not API-stable. Pin it to an exact version. Because of its licence, **Waxwing is GPL-3.0-or-later**.
- With `--session`, niri forces `XDG_CURRENT_DESKTOP=niri`. A `waxwing-portals.conf` will therefore never be read. Portal config comes from `niri-portals.conf`.
- `include` works only at the top level, is positional (later wins), and every included file is live-reloaded. Named workspaces always exist, even when empty.
- Bars go on the **top** layer. Background and bottom layers zoom out with the workspaces in the overview. Only the **overlay** layer shows over a fullscreen window.
- niri needs working GPU acceleration. In a VM, enable 3D.
- On NVIDIA, niri can hold close to 1 GB of VRAM without a driver application profile (`GLVidHeapReuseRatio` = 0). See the Nvidia page in the niri wiki.

**Quickshell** (the Qt/QML shell toolkit)
- 0.3.1 was the newest tagged release I found; the main branch says 0.3.2. It ships modules for layer-shell windows, session lock, PAM, polkit agent, notifications, tray, MPRIS, PipeWire, UPower, Bluetooth, NetworkManager, idle, screen capture, greetd, `ext-workspace` and background blur.
- It has **no niri-specific module**. You write the niri IPC client.
- It uses private Qt APIs and must be rebuilt for each Qt release. Packaging has to account for this.
- Known risk: Noctalia, a popular niri shell, left Qt in 2026 and reported about 300 MB of RAM per monitor on the old stack. Section 5 has a memory budget because of this.

**Where the main pieces are packaged**

| Distro | niri + xwayland-satellite | Quickshell |
|---|---|---|
| Arch | official repos | official repos |
| Fedora | niri: author's COPR `yalter/niri` (check whether Fedora's own version is new enough). Satellite: official | check official first, then COPR |
| openSUSE Tumbleweed | official repos | check official first, then OBS |
| openSUSE Leap 16.0 | **no official niri package** | build in OBS |
| Debian 13 / testing / sid | **in no Debian suite** as of mid-December 2026 | testing, sid, and trixie-backports |
| Ubuntu 25.10+ | third-party PPAs only | check official first, then PPA |
| Void | official repos | check |
| Gentoo | GURU overlay | GURU overlay |
| NixOS | nixpkgs, or the community niri flake | nixpkgs |
| AerynOS | official repos | check |

Debian, Ubuntu and Leap users will need niri from us. Plan for building and maintaining those packages. It is a real cost, not a footnote.

---

## 3. Human versus AI: the design brief

This section matters as much as any feature.

### 3.1 What makes an interface feel generated

Collected from designers' write-ups, reviews of AI-built Linux desktops, and audit checklists people run on generated UIs. The sources are at the end.

**Defaults nobody chose.** Purple-to-blue gradients. Inter. Every item in its own rounded card with a thin border and a soft shadow. Cards inside cards. Emoji as icons. Glows and blurred colour blobs. The same corner radius on everything. Tiny uppercase labels above every heading.

**Decoration posing as information.** Pulsing green dots on things that are always fine. "Active", "Live" and "Secure" pills that never change. Graphs with nothing behind them.

**Copy that sells.** "Seamless", "effortless", "elevate", "powerful". Developer notes leaking into the UI. Error messages that apologise and explain nothing.

**The rice version.** Linux has its own set: a bar chopped into floating pills, blur on every surface, a rainbow border, a huge clock widget, a fake terminal greeting, a copy of last decade's macOS. One reviewer of an AI-built desktop called it stale-looking and mocked its grand prose, then pointed out it had no working audio and no screen lock. **The basics come before the flourishes.**

**The second-choice trap.** Ban purple and Inter, and models all move to the same next thing: cream background, big serif headings, terracotta accent, monospace captions. That look now reads as generated too. Do not land there.

**Faked imperfection.** Paper grain, wobbly lines, random rotation, "handwritten" fonts. Researchers at Nielsen Norman Group warn that a handmade look the product doesn't live up to costs trust. Skip it.

### 3.2 What makes one feel human

- **Somebody decided.** There is a point of view, and it is the same one everywhere.
- **It finishes things.** Empty states, error states, long names, 200% scale, right-click menus, keyboard paths. Craft shows up in details nobody asked for.
- **It knows its job.** Dense where you scan, roomy where you read. Not evenly padded everywhere.
- **It talks like a person.** Short, specific, a little dry.
- **It has one or two odd, specific ideas** you couldn't swap into another product.
- **It leaves you alone.** Nothing moves unless something happened.

### 3.3 Waxwing's own look

**One idea carries the colour.** A waxwing is a quiet grey-brown bird with small, very saturated red tips on its wings and a yellow band at the end of its tail. Copy that. Surfaces are calm neutrals with a slight tint from the wallpaper. One strong colour, called **tip**, appears only at the ends of things and only where something is active: the lit workspace, the focused window border, the end of a slider, today's date. A second, called **tail**, marks what needs attention. Tip should never cover more than about 4% of a normal screen. Do not flood panels with the accent.

**One idea carries the bar.** Workspaces are candles. Section 6.1 has the details. Everything else on the bar stays plain so this can be the thing people remember.

**Shape.** The bar is one solid strip attached to the screen edge. No floating pills, no gaps between groups except empty space. Panels hang from the bar and share its edge, so their top corners are square and their bottom corners are 10 px. Windows get 8 px. Buttons get 6 px. Text fields get 4 px. Radius means something here: more rounding means further from the edge of the screen.

**Lines and depth.** Separate things with space first, then a hairline, then a change of surface. No drop shadows inside panels. One soft shadow under a panel, so it reads as in front of windows. Blur is off by default and available as a setting.

**Type.** Atkinson Hyperlegible Next for the interface and Atkinson Hyperlegible Mono for numbers that change. Both are OFL. They were drawn for the Braille Institute so letters are hard to confuse, which gives them a real reason to exist and a recognisable shape. Bundle them, and fall back to the system UI font. Sizes: 13 px body, 12 px bar, 11 px secondary, 18 px panel heading. Two weights only. Sentence case everywhere. Cherry Bomb One is for the wordmark in the logo and nothing else.

**Icons.** Draw our own set of about 60 SVG symbols on a 16 px grid: 1.5 px stroke, round caps, and one deliberate habit so they look like a family (a single small gap in the outline, always at the lower right). Do not ship Material Symbols, Lucide or a Nerd Font as the interface icon set. Fall back to the user's icon theme for anything missing.

**Motion.** Panels open in 160 ms and close in 110 ms, sliding from the bar. Use springs with no visible bounce. Input works during the animation, never after it. Nothing loops while idle. Respect reduced motion, and offer "off".

**Words.** Rules for every string:
- Say what happened, then what to do. "Couldn't reach the printer. Check that it's on."
- Buttons name the action: "Delete 3 files", not "OK".
- No exclamation marks, no "please", no "oops", no marketing words.
- Empty states are one plain line. Notifications: "Nothing new." Calendar: "Nothing on this day." Clipboard: "Copy something and it shows up here."

**A budget of five small jokes.** These are the only ones. Do not add more.
1. The focus timer is a candle that burns down.
2. The bird on the bar closes its eyes when Do Not Disturb is on (`waxwing-icon-asleep.svg`, and a matching symbolic version you draw).
3. Locking the screen snuffs a small flame, with one wisp of smoke, 500 ms, once.
4. Waxwings get tipsy on fermented berries. Click the bird five times in the About page and the wordmark leans over for a minute.
5. If the user has set a birthday, that day in the calendar gets a candle.

### 3.4 Honesty about who made it

This desktop is meant to feel human. It must not lie about how it was built. No "handcrafted by humans", no invented team, no fake testimonials. The README says plainly that it was built with an AI coding agent under my direction. Some projects and stores have rules about this: Flathub has rejected heavily AI-generated submissions, and niri's own artwork repo does not accept AI-generated art. Check the rules before submitting anything anywhere, and leave submitting to me.

### 3.5 The review you run on yourself

At the end of every milestone, take real screenshots in light and dark, with three different wallpapers, and answer these in `docs/design-log.md`:

1. Cover the logo. Could this be any other shell? What would give it away?
2. Is anything on screen moving, glowing or labelled without telling me something?
3. Count the bordered rounded boxes. Which can go?
4. Read every visible string aloud. Which would nobody say?
5. Did I drift into cream, serif and terracotta?
6. What did I leave unfinished because it was boring?

Fix what you find before moving on. A checklist only removes noise; it doesn't supply taste. If something passes all six and still looks dull, say so and propose one change.

---

## 4. Ground rules

- **Never touch the user's own niri setup.** Do not edit `~/.config/niri/`. Waxwing has its own session and its own config directory.
- **The user's file wins.** Anything we generate is included before a `user.kdl` we never write to.
- **Validate before applying.** Run `niri validate` on generated config first. If it fails, keep the old file and say what broke.
- **Every write is atomic.** Temp file, fsync, rename. Keep the last five versions of settings.
- **Nothing phones home.** No analytics. Weather, calendar feeds and update checks are off until switched on, and each one says which server it contacts.
- **No root daemon.** Use polkit, logind and udev rules. If a feature needs root, ask at that moment and say why.
- **Say what you didn't test.** If you can't run niri where you are, say so and give me the exact commands to run. Never write "tested" about something you only compiled.
- **Do not fake a feature.** If a sensor or service isn't there, hide the widget or say so. No placeholder numbers.
- **No unexplained dependencies.** Each one goes in `docs/dependencies.md` with the reason and the package name per distro.
- **Study, don't copy.** Dux Modular Shell (MIT, the former DankMaterialShell), Noctalia, and the niri wiki are worth reading for how they solve hard problems. Do not copy their look. If you reuse code, keep its licence and credit it.
- **Comment the why.** Skip comments that repeat the code. Commit messages are short and say what changed.

---

## 5. How it's built

### 5.1 Pieces

| Piece | Language | Job |
|---|---|---|
| `waxwing-shell` | QML on Quickshell | Bar, panels, launcher, notifications, on-screen displays |
| `waxwing-lock` | QML on Quickshell, **separate process** | Lock screen. A shell crash must never affect it |
| `waxwing-settings` | QML on Quickshell, separate process | Settings app. Uses no memory when closed |
| `waxwingd` | Rust | niri events, sensors, colours, settings, clipboard, calendar store, config generator |
| `waxwing` | Rust | Command line for everything, also used by keybinds |

The shell and daemon talk over a Unix socket in `$XDG_RUNTIME_DIR/waxwing/`, mode 0600, one JSON message per line, with a version number in the first message. The daemon pushes; the shell never polls.

**Why QML.** It hot-reloads, users can edit it, and one toolkit covers bar, lock and settings, which is what makes deep customization possible. The cost is memory. Hold these limits, measured as PSS with `smem`:

| State | Limit |
|---|---|
| Shell, one 1440p monitor, idle for 10 minutes | 200 MB |
| Each extra monitor | +35 MB |
| `waxwingd` | 25 MB |
| Shell CPU at idle, default sensor interval | under 0.5% of one core |
| Growth over 8 hours of normal use | under 20 MB |

To get there: load panels on first open and free them after 60 seconds closed; set `sourceSize` on every image; let a separate wallpaper process own the full-size picture; share one model across monitors; create no hidden windows. **If you miss the limit at the end of milestone 3, stop and show me the numbers** before adding anything else. A rewrite in a native toolkit is cheap then and very expensive later.

### 5.2 Session

- `/usr/share/wayland-sessions/waxwing.desktop` runs `waxwing-session`.
- `waxwing-session` sets `NIRI_CONFIG=$XDG_CONFIG_HOME/waxwing/niri/config.kdl` and `WAXWING_SESSION=1`, runs `niri-session`, and on exit removes both from the systemd user environment. Without that last step, logging into plain niri afterwards would load our config.
- On systemd, our units are `WantedBy=graphical-session.target` with `ConditionEnvironment=WAXWING_SESSION=1`, `Restart=on-failure`, and a start limit.
- Without systemd (Void, Gentoo with OpenRC, Alpine, Artix, Chimera with dinit), run `niri --session` and start our processes from the generated config. `waxwing start` must be safe to run twice.
- If the shell crashes three times in a minute, start it in safe mode: default settings, no plugins, and a notice with "Try my settings again" and "Open the log".

### 5.3 niri config

This structure and these files parse with niri 26.12. Keep it valid.

```kdl
// ~/.config/waxwing/niri/config.kdl
// Waxwing writes the files in generated/. This file and user.kdl are yours.
include "generated/base.kdl"      // input, layout, animations, binds
include "generated/palette.kdl"   // colours only, rewritten on wallpaper change
include "generated/rules.kdl"     // rules made in Settings
include optional=true "user.kdl"  // last, so it always wins
```

```kdl
// generated/base.kdl (excerpt)
prefer-no-csd
hotkey-overlay { skip-at-startup; }

layout {
    gaps 10
    background-color "transparent"
    focus-ring { off; }
    border { on; width 2; }
}

// The wallpaper stays put behind the workspaces in the overview.
// Check the real namespace with: niri msg layers
layer-rule {
    match namespace="^(waxwing-wallpaper|wallpaper|awww-daemon.*)$"
    place-within-backdrop true
}
// Start typing in the overview and the launcher picks it up.
layer-rule {
    match namespace="^waxwing-launcher$"
    focus-on-type-in-overview true
}
layer-rule {
    match namespace="^waxwing-notifications$"
    block-out-from "screencast"
}
window-rule {
    geometry-corner-radius 8
    clip-to-geometry true
}

binds {
    Mod {
        release { toggle-overview; }
    }
    Mod+Space hotkey-overlay-title="Search" { spawn "waxwing" "launcher" "toggle"; }
    Mod+N hotkey-overlay-title="Notifications" { spawn "waxwing" "panel" "toggle" "notifications"; }
    Mod+Grave hotkey-overlay-title="Scratchpad" { spawn "waxwing" "scratchpad" "toggle"; }
    Super+Alt+L { spawn "waxwing" "lock"; }
    XF86AudioRaiseVolume allow-when-locked=true { spawn "waxwing" "volume" "up"; }
    Ctrl+Alt+Tab { focus-panel-next; }
}

switch-events {
    lid-close { spawn "waxwing" "lock"; }
}
```

Start from niri's own default binds and keep them wherever they make sense, so niri documentation still applies. `place-within-backdrop`, `release` and `focus-on-type-in-overview` depend on the niri version: the generator must leave out what the running version can't parse.

### 5.4 Colours from the wallpaper

Write this in Rust inside `waxwingd`. Same picture in, same colours out, every time.

1. Decode the wallpaper, shrink to 160 px on the long edge, convert to OKLab.
2. Run weighted k-means with 8 clusters and a fixed seed.
3. **Tip:** the cluster with the best mix of chroma and area. Ignore anything with chroma under 0.04, or nearly black or white.
4. **Tail:** the next good cluster at least 50° of hue away. If there isn't one, rotate tip by 70°.
5. **Neutrals:** the hue of the largest cluster, with chroma held at 0.02 or less.
6. **Greyscale wallpapers:** keep neutral greys and use the candle red from the logo as tip.

Lightness targets in OKLCH. I checked these against WCAG contrast around the whole hue circle:

| Role | Used for | Dark L | Light L |
|---|---|---|---|
| `ground` | bar, panels | 0.21 | 0.955 |
| `raised` | hover, fields, menus | 0.30 | 0.90 |
| `line` | hairlines | 0.36 | 0.84 |
| `ink` | main text | 0.93 | 0.25 |
| `ink-soft` | secondary text | 0.75 | 0.47 |
| `tip` | active things only | 0.66 to 0.74 | 0.44 to 0.50 |
| `tail` | needs attention | 0.78 | 0.55 |

`good`, `warn` and `hot` keep fixed hues near 150, 80 and 27, shifted at most 12° toward tip so they sit with the palette but still mean the same thing. If tip and `hot` come out too close to tell apart, give `hot` an icon as well as a colour. In fact never rely on colour alone anywhere.

Enforce in code, with a unit test over 200 random images: `ink` on `ground` at least 7:1, `ink-soft` on `raised` at least 4.5:1, `tip` against `ground` at least 3:1, and text placed on tip at least 4.5:1. If a colour fails, move its lightness and keep its hue.

**Where colours go.** Our own surfaces, niri borders, GTK 3 and 4 (including libadwaita's named colours), Qt through qt6ct, the terminals foot, kitty, Alacritty, Ghostty and WezTerm, plus btop, bat, fzf, Neovim, and Helix. Optional: Firefox through pywalfox, Vesktop, VS Code, Zed, Spotify through spicetify. Each target is one template file and can be switched off. Never overwrite a user's config; write a separate file and add an include line only after asking. Set the desktop light/dark preference and nearest accent colour through gsettings so Flatpak apps follow.

**Controls.** Choose from five colours found in the picture; pick any colour by hand; pin the palette so wallpaper changes don't affect it; strength slider from almost grey to vivid; higher-contrast switch; light, dark, or follow sunset. A dozen fixed palettes for people who don't want any of this, including Gruvbox, Nord, Catppuccin and Solarized with credit.

**The change should look good.** Crossfade every surface together over 400 ms. Aim for under 700 ms from choosing a wallpaper to the whole desktop having changed.

### 5.5 Sensors

One sampler in `waxwingd`. Every 2 seconds by default, every 1 second while the system panel is open, paused when the screen is locked or off.

- **CPU use:** differences in `/proc/stat`, total and per core. **Temperature:** hwmon `k10temp` (prefer Tdie, then Tctl), `coretemp` (Package), `zenpower`, then thermal zones for ARM. Find sensors by name; hwmon numbers change between boots.
- **RAM:** `MemTotal` minus `MemAvailable`. Show zram and swap separately. **Temperature:** hwmon `spd5118` on DDR5, `jc42` on some DDR4. Most laptops and older machines have neither. If so, show usage only and don't leave a gap.
- **AMD GPU:** `gpu_busy_percent`, `mem_info_vram_*`, and the card's own hwmon.
- **NVIDIA GPU:** NVML, loaded at runtime so the package doesn't depend on the driver.
- **Intel GPU:** per-client engine time from `/proc/*/fdinfo` for `i915` and `xe`. Only the user's own processes are readable, so label it "your apps". Integrated graphics usually share the CPU's sensor; say that instead of repeating the number as if it were separate.
- **Do not wake a sleeping GPU.** On hybrid laptops read `power/runtime_status` first. If it says suspended, show "asleep" and touch nothing else.
- Also: disk space and activity, network speed, fan speeds, battery power draw, and pressure stall info.

---

## 6. The bar

One strip, 34 px tall, on the top layer. Default layout:

```
 (bird) ▏▎▍i ▏   Firefox: niri wiki   │ pins: ▣ ▣ ▣ ▣ ▣ │   CPU 12% 54°  GPU 3% 41°  RAM 9.2G 44°   tray  ⌁ ♪ ▮   Wed 30 Dec  13:53
 menu  workspaces  focused window           pinned apps         system                                 status        date and time
```

Every group can be moved, hidden or duplicated. The bar can sit on any edge, auto-hide, or differ per monitor. Vertical bars rotate the layout and not the text.

### 6.1 Workspaces, drawn as candles

niri's workspaces are a vertical stack; its logo is a lit candle. So each workspace is a small wax candle, left to right for top to bottom.

- **Height shows how full it is.** Empty: a 5 px stub. One window: 9 px. Two or three: 12 px. Four or more: 15 px. Width 7 px, colour `ink-soft`.
- **The active one is lit.** It has the flame from our logo on top, in tip.
- **Needs attention:** the flame shows in tail, flickers once, then stays still.
- **On another monitor:** hollow outline.
- Hold Super for 300 ms and numbers appear. Hover for the name and a list of windows.
- Click to switch. Scroll to move through them. Drag to reorder. Drop a window icon on one to send it there. Right-click to name it, move it to another monitor, or give it its own wallpaper.
- niri always keeps an empty workspace at the bottom. Show it as the stub, so it reads as "new".

Other styles in settings: numbers, names, dots, app icons, and **strip**, a tiny map of the current workspace with one block per column, width to scale, and the visible part marked. niri scrolls sideways forever, so being able to see where you are is worth having. Offer strip as an extra widget beside the candles too.

### 6.2 Pinned apps

- Eight by default, 20 px icons, any number allowed.
- A 2 px line under an icon means it's running. Tip colour if focused. Two short lines for two or more windows.
- Click launches it, or focuses it, or cycles its windows. Middle-click opens a new window. Scroll cycles. Right-click shows the app's own actions, its windows, "Unpin" and "Open on workspace...".
- Pin by dragging from the launcher, or right-click any running app and choose Pin. Drag to reorder.
- Drop a file on a pin to open it with that app.
- `Super+Alt+1` to `9` triggers pins 1 to 9.
- Optional: show running apps that aren't pinned, after a gap.

### 6.3 Date, and the full calendar

The bar shows date and time in the user's locale. Click for the calendar. Right-click to copy the date in several formats, including ISO.

- Month grid with today marked in tip. Scroll changes month, click the month name for a year view, "Today" returns.
- First day of week from the locale. Week numbers optional.
- Up to three dots under days with events, coloured by calendar. Choosing a day lists its events beside the grid.
- **Add an event by typing:** "dentist fri 3pm for 45m". Show what was understood before saving.
- Local calendars in the vdir format (one `.ics` per event), so khal and vdirsyncer work with the same files. Read-only subscriptions to `.ics` links. CalDAV and GNOME Online Accounts later.
- Repeating events, time zones and daylight saving must be right. Use a real library and test the awkward cases.
- Reminders as notifications, with snooze.
- Type to jump: "3 mar", "in 6 weeks", "next friday".
- World clocks with a slider that shows what time it is there when it's 5pm here.
- Timer, stopwatch, alarms, and the candle focus timer.
- Full keyboard use: arrows, PageUp and PageDown, Home, `n` for new.

### 6.4 CPU, GPU, RAM

Plain numbers in the mono face with fixed-width slots, so the bar never shifts. `ink-soft` normally. Past the warning point the number changes to `warn` and gains a small mark. Hovering lists the top three processes.

Each reading can be a number, a small graph, or hidden until it passes a limit. "Only when it matters" is a good option for people who like a quiet bar.

Clicking opens the system panel: two minutes of history per sensor, per-core bars, video memory, disks, network, fans, top processes with "Quit" and "Force quit", power profile switch, and "Open btop". Temperatures in °C or °F.

### 6.5 The rest

- **Focused window:** title, trimmed in the middle. Right-click for window actions, including "Make a rule for this app".
- **Tray:** full StatusNotifier support with menus, and an overflow for ones you've hidden. Old X11 tray icons through a bridge, later.
- **Status:** network, sound, Bluetooth and battery in one cluster that opens quick settings. Show only what's true: no Bluetooth icon without an adapter.
- **Media:** hidden unless something is playing.
- **Privacy:** a mark in tail while the microphone, camera or screen is in use. It names the app. For screen sharing, a click stops it, using niri's cast events and `stop-cast`.
- **Also available:** keyboard layout, weather, updates, notes, timer, VPN, caffeine, colour picker, clipboard, Do Not Disturb, custom script.

---

## 7. Everything else on screen

Marks: **[1]** first release, **[2]** soon after, **[3]** later. Do not start a [2] while any [1] is unfinished.

**Launcher [1]**
- One box for apps, open windows, settings pages, files, calculator, unit and currency conversion, emoji and symbols, clipboard, SSH hosts, and commands. Ranked by what you actually use, stored locally, and easy to clear.
- `Mod+Space`, or just type in the overview. Arrow keys, `Tab` for more actions, `Ctrl+Enter` to open on a new workspace.
- First results within 50 ms of a key press. File results may arrive later but must not move what's under the cursor.
- [2] Web search shortcuts you define. A command palette for every Waxwing action.

**Notifications [1]**
- Grouped by app, with actions, inline reply and images. History, search, and per-app rules for quiet, hide on lock screen and never show.
- Do Not Disturb with a schedule, automatic while sharing the screen or in a fullscreen game. Critical ones still come through.
- After Do Not Disturb, one line: "6 while you were away."
- [2] Snooze.

**Quick settings [1]**
- Wi-Fi with a proper list and password entry, Bluetooth pairing, sound with per-app volume and output switching, brightness, night light, power profile, VPN, Do Not Disturb, dark mode, keep awake.
- External monitor brightness over DDC, with a clear note when the I²C permission is missing.
- [2] Hotspot, Wi-Fi QR sharing, battery charge limit on ThinkPads and others that support it.

**Lock, idle and power [1]**
- `ext-session-lock` with PAM. Password and fingerprint together. Caps Lock and layout indicators. Media controls. Notification count only, by default.
- PAM setup differs per distro. **If ours is missing or broken, refuse to lock and say so**, so nobody is shut out of their own machine.
- Lock before sleep, reliably. Dim, lock, screen off, sleep, with separate times for battery and mains. Hold off for video, games and calls.
- Power menu with a 5 second undo for shutdown and restart.
- [2] A matching greetd login screen.

**Clipboard [1]**
- History of text, images, files and colours, with search and pinning. Skips anything password managers mark as sensitive. Clears on a schedule. Private mode.
- [2] Actions by type: open a link, preview a colour, paste as plain text, read a QR code from an image.

**Screenshots and recording [1]**
- Use niri's own screenshot tools, then offer a small preview: copy, save, annotate, drag it straight into an app.
- [2] Annotation with arrows, boxes, text, blur and crop. Recording to video or GIF. Copy text from a region with Tesseract. A colour picker with history. An on-screen ruler.

**Windows and workspaces**
- [1] **Scratchpad.** Send any window away and bring it back with one key. niri has no built-in one, so use a named workspace and floating windows. That workspace always exists and can still be reached by keyboard; hide it from the bar and write down the limitation. Look at how existing niri scratchpad tools handle it.
- [1] **Rules without editing files.** Click a window, choose what should happen every time: float, size, workspace, monitor, opacity, hide from screen sharing. Show the KDL it makes.
- [2] **Save and restore a workspace.** Name a layout such as "stream" or "homework" and reopen those apps in those columns.
- [2] Reopen the last closed app. Keep a window visible on every workspace. Picture-in-picture that remembers its corner. A game mode that turns off animations, sets fullscreen-only VRR, silences notifications, and tells you what it changed.

**Monitors [1]**
- Drag to arrange, with resolution, refresh rate, scale, rotation and VRR. Changes undo themselves after 15 seconds unless confirmed.
- Remembers each set of monitors and applies it when they return.

**Wallpaper [1]**
- Browser for your folders, with fast thumbnails. Different picture per monitor or workspace, light and dark pairs, fill modes with a focal point you set, slideshows.
- Start by driving `awww` or `swaybg`. [2] Our own small wallpaper process.
- Ship six wallpapers. Use CC0 or openly licensed photographs and credit each photographer in the picker. The default should be red rowan berries on a frosted branch, which is what waxwings eat and which gives a cool grey palette with a red tip. If you can't find one with a licence you can verify, ask me. Don't generate one.

**Other**
- [1] Volume and brightness displays. Polkit prompts in our style that show the command. A shortcut viewer you can search. First-run setup in four screens: look, layout, pins, keys. All of it skippable.
- [2] Updates widget covering apt, dnf, zypper, pacman, Flatpak and fwupd, which lists what's waiting and opens a terminal to do it. Phone link through KDE Connect. Removable drives. Quick notes in plain Markdown. On-screen keyboard. Screen time, local only.
- [3] Desktop widgets. Handing the clipboard between two of your own machines. Translating selected text on-device.

---

## 8. Customization

Aim for three levels, and nobody should be forced up a level.

**1. Settings app.** Search across everything. Every change applies live. Every setting has "Reset", and every page shows which ones you've changed. **Edit mode** for the bar: click Edit, drag widgets around on the real bar, click one for its options.

**2. One text file.** `~/.config/waxwing/waxwing.toml` holds everything the app can change. The app writes to it without destroying your comments or order (use `toml_edit`). Edits apply on save. Mistakes are reported with the line number, and the last good settings stay active.

```toml
[bar]
edge = "top"
height = 34
left = ["menu", "workspaces", "window-title"]
center = ["pins"]
right = ["system", "tray", "privacy", "status", "clock"]

[bar.monitor."DP-2"]
right = ["clock"]

[workspaces]
style = "candles"      # candles, numbers, names, dots, icons, strip

[system]
show = ["cpu", "gpu", "ram"]
temperature = "c"
warn = { cpu = 85, gpu = 83, ram = 80 }
only_when_high = false

[colour]
source = "wallpaper"   # wallpaper, fixed, or a palette name
strength = 0.6
mode = "sunset"        # light, dark, sunset
```

**3. Code.**
- **Design tokens.** Every colour, size, radius, spacing and duration in the shell comes from one file. No magic numbers in components. Override any of them.
- **Script widgets.** Any program that prints JSON can be a widget. Accept Waybar's custom-module format so existing scripts work.
- **Plugins in QML.** Bar widgets, panels, launcher sources and colour templates. A documented, versioned API and a `waxwing plugin new` template. Plugins run with your permissions, so say that at install, show the source, and list what each one claims to use. Disable one automatically if it crashes the shell.
- **Hooks.** Run a command on wallpaper change, palette change, lock, unlock, monitor change, battery level, or workspace change.
- **Looks.** Export colours, layout, tokens and wallpaper as one `.waxwing` file. Importing shows what will change and can be undone. A look can never contain code.

**Command line.** Everything in the interface also works as a command, with `--json` output and shell completions: `waxwing wallpaper set`, `waxwing colour pick`, `waxwing panel toggle calendar`, `waxwing dnd on`, `waxwing layout save homework`.

---

## 9. Quality

**Accessibility, from the start.** Every panel works by keyboard with visible focus. `focus-panel-next` reaches the bar. Names and roles for Orca. Text scaling to 200% without clipping. High contrast, reduced motion, larger click targets, colour-blind-safe status marks. Right-to-left layouts.

**Languages.** Every string goes through translation from day one. Dates, numbers and units follow the locale.

**Real hardware.** Fractional scaling, mixed-scale monitors, hotplugging while a panel is open, docking while asleep, suspend and resume, hybrid graphics, no battery, no Wi-Fi, no Bluetooth, a 1366×768 screen, an ultrawide.

**`waxwing doctor`.** Checks niri version, portals, PAM, xwayland-satellite 0.7 or later, PipeWire, polkit, GPU driver, fonts, permissions and the NVIDIA profile. Each line is pass, warning or fail, with the exact command to fix it on this distro. It can write a report with usernames, hostnames and Wi-Fi names removed.

**Portals.** File pickers use Nautilus under niri's stock portal config, so recommend it. If someone prefers another file manager, offer to write a user-level portal file, and explain that it affects plain niri sessions too. Global shortcuts for apps need `gnome-control-center` or a shell that implements the settings side; recommend the first for now.

**Tests.** Unit tests for colours, sensor parsing (with saved `/proc` and `/sys` samples from AMD, NVIDIA and Intel machines), config generation, dates, and migration. A recorded niri event stream to replay against the shell. Generated KDL checked with `niri validate` for 26.04 and 26.12. Container installs for every distro in CI. Screenshot comparisons in light and dark at 100%, 150% and 200%.

**Packages.**
- Real packages, not a script that copies files. `.deb`, `.rpm`, `PKGBUILD`, a Nix flake with NixOS and Home Manager modules, a Void template and a Gentoo ebuild.
- Use the openSUSE Build Service for Debian, Ubuntu, Fedora and openSUSE from one place. Build niri and xwayland-satellite there too for Debian, Ubuntu and Leap.
- Rebuild automatically when Qt changes, because Quickshell needs it.
- Split packages: `waxwing`, `waxwing-greeter`, `waxwing-wallpapers`, `waxwing-doc`.
- An installer script may add our repo and install the packages. It prints each command before running it, asks once, and never pipes anything to a root shell. An uninstaller that leaves the system as it was.
- Atomic systems (Silverblue, Kinoite, Bazzite, MicroOS): document layering first, build a system extension later.
- Alpine, Chimera, Guix and Artix: aim for "builds and runs, steps documented".

**Docs.** Install page per distro, a five-minute tour for people new to niri, a page for each settings section, the plugin guide, and a "coming from Waybar, GNOME, KDE" page. Real screenshots. Written like a person helping a friend.

---

## 10. Order of work

Stop at the end of each milestone. Show me screenshots, what works, what doesn't, memory numbers, and what you want to do next. Wait for my go-ahead.

**0. Look around.** Confirm section 2 is still true. Check the name. Write `docs/plan.md` with risks and anything in this prompt you disagree with. No feature code.

**1. It starts.** Session file, daemon, socket, niri event stream, an empty bar on each monitor, config generation.
*Done when:* I can log in and out, plug in a monitor, kill the shell and see it return, then log into plain niri and find it untouched.

**2. The bar.** Candles, pins, clock, a full month calendar (events come in milestone 5), system readings, window title, tray. Settings from the text file.
*Done when:* all four bar features I asked for work on the RTX 4060 desktop and the ThinkPad, and I could use it for a day.

**3. Colour.** Wallpaper picker, palette, GTK, Qt, terminals, niri borders, light and dark.
*Done when:* twenty very different wallpapers all give a readable desktop, including one that's pure black and white. **Memory check here.**

**4. Safe to live in.** Lock, idle, sleep, notifications, polkit, volume and brightness, power menu, quick settings.
*Done when:* 50 suspend and resume cycles never show an unlocked desktop, and I can join Wi-Fi and pair headphones without a terminal.

**5. Nice to live in.** Launcher, calendar events and timers, system panel, clipboard, screenshots, scratchpad, monitor settings, rules.
*Done when:* I uninstall my previous launcher and don't miss it.

**6. Yours.** Settings app, bar edit mode, looks, script widgets, first run, shortcut viewer.
*Done when:* somebody who has never seen a config file can move the clock and change the colours.

**7. Everyone else's.** Packages, CI, `doctor`, docs, translation setup, accessibility pass.
*Done when:* a clean install works on Debian 13, Arch, current Fedora, Tumbleweed and Leap 16, each followed by a clean uninstall.

**8. Polish.** Run the section 3.5 review over every surface. Fix the boring things. Then the [2] list, one at a time.

---

## 11. Repository

```
waxwing/
├── README.md              what it is, screenshots, install, how it was made
├── LICENSE                GPL-3.0-or-later
├── assets/logo/           CC BY-SA 4.0, see its README
├── assets/icons/          our symbol set
├── crates/
│   ├── waxwingd/          niri/ sensors/ palette/ calendar/ clipboard/ config/
│   ├── waxwing-cli/
│   └── waxwing-proto/     messages shared by daemon and CLI
├── shell/
│   ├── tokens/            every colour, size and duration
│   ├── parts/             buttons, sliders, lists, fields
│   ├── bar/  panels/  launcher/  notifications/  osd/
│   ├── lock/  settings/  greeter/
│   └── i18n/
├── templates/             one file per themed app
├── session/               desktop file, session script, systemd and dinit units
├── packaging/             debian/ rpm/ arch/ nix/ void/ gentoo/
├── tests/                 fixtures/ replay/ screenshots/
└── docs/                  plan, design log, dependencies, user guide, plugin guide
```

**Logo.** `waxwing-icon.svg` is the full-colour bird, for 24 px and up. `waxwing-symbolic.svg` is one colour, for the bar and 16 px, tinted with `ink`. `waxwing-icon-asleep.svg` is for Do Not Disturb. `waxwing-wordmark.svg` is for the README, About page and login screen. The flame and the wax stub are adapted from niri's logo, which is CC BY-SA 4.0, so these files carry the same licence and need the credit in `assets/logo/README.md`. Keep the full-colour version in its own colours. Only the symbolic one follows the wallpaper.

---

## 12. Before you call anything finished

- [ ] Works with the keyboard alone and with the mouse alone
- [ ] Has an empty state, a loading state and an error state, each written like a person wrote it
- [ ] Survives a 90-character title, a missing icon, no network, and a monitor unplugged halfway through
- [ ] Readable in light and dark, at 100% and 200%
- [ ] Can be changed or switched off in settings, in the file, and by command
- [ ] Uses tokens only
- [ ] Didn't raise idle CPU or memory past the limits
- [ ] Is documented
- [ ] You ran it, or you told me you couldn't

Begin with milestone 0.

---

## Sources behind sections 2 and 3

**Interfaces and AI**
- Audit checklist of generated-UI habits, and why bans alone fail: https://yage.ai/share/llm-ui-smells-two-step-audit-en-20261212.html
- Why AI-built sites share one look: https://dev.to/alanwest/why-every-ai-built-website-looks-the-same-blame-tailwinds-indigo-500-3h2p
- Review of an AI-built Linux desktop: https://www.omgubuntu.co.uk/2026/07/starling-ai-built-linux-desktop
- Flathub's AI submissions, by the numbers: https://omgubuntu.co.uk/2026/07/flathub-ai-slop-ban-data
- Handmade design, benefits and warnings: https://nngroup.com/articles/handmade-designs
- Faking "realness" on a computer: https://www.itsnicethat.com/articles/elizabeth-goodspeed-on-analogue-creative-industry-290126
- Craft as the details nobody asked for: https://world.hey.com/kostac/the-return-of-craft-fb5a488b

**niri and shells**
- niri wiki: https://niri-wm.github.io/niri/
- niri logo and its licence: https://niri-wm.github.io/niri/Name-and-Logo.html
- niri artwork rules: https://github.com/niri-wm/artwork
- niri 26.12: https://www.phoronix.com/news/Niri-26.12-Released
- Quickshell: https://github.com/quickshell-mirror/quickshell
- Noctalia on leaving Qt: https://noctalia.dev/blog/announcing-noctalia-v5
- Debian status of niri: https://github.com/tuna-os/tunaos-packages/issues/1260
