//! Holds everything the daemon knows, and does the actual work when
//! something changes. commands.rs decides which function to call.

use crate::calendar::Calendar;
use crate::clipboard::Clipboard;
use crate::hub::Hub;
use crate::niri::{self, World};
use crate::settings::Settings;
use crate::screentime::Counter;
use crate::wallpaper::{self, Wallpaper};
use crate::windows::Memory;
use crate::{breaks, capture, desktop, effects, focus, forecast, gamemode, kdl, palette, power, sun, templates, todo, util};
use chrono::{Datelike, Local, NaiveTime, Offset, Timelike};
use serde_json::{json, Value};
use std::collections::BTreeMap;
use std::fs;
use std::path::PathBuf;
use std::process::{Child, Command, Stdio};
use std::sync::atomic::{AtomicBool, AtomicUsize, Ordering};
use std::sync::{Arc, Condvar, Mutex};
use std::time::{Duration, Instant};

/// Monitor settings that go away again unless somebody says they're fine.
struct Trial {
    before: String,
    monitors: Vec<Value>,
    started: Instant,
}

pub struct App {
    pub hub: Hub,
    pub settings: Mutex<Settings>,
    pub world: Mutex<World>,
    pub version: Mutex<(u32, u32)>,
    pub clipboard: Mutex<Clipboard>,
    pub clipboard_private: AtomicBool,
    clipboard_watcher: Mutex<Option<Child>>,
    pub wallpaper: Mutex<Wallpaper>,
    pub scratchpad: Mutex<Vec<u64>>,
    pub usage: Mutex<BTreeMap<String, f64>>,
    /// How many panels want the detailed sensor readings right now.
    pub sensor_watchers: AtomicUsize,
    caffeine: Mutex<Option<Child>>,
    nightlight: Mutex<Option<Child>>,
    pub timer: Mutex<Option<Value>>,
    /// The monitor setup being tried out right now, if there is one.
    trial: Mutex<Option<Trial>>,
    locked: Mutex<bool>,
    lock_changed: Condvar,
    /// The settings from before each look, newest last.
    look_before: Mutex<Vec<BTreeMap<String, Value>>>,
    last_dark: Mutex<Option<bool>>,
    last_hour: AtomicUsize,
    pub windows: Mutex<Memory>,
    pub recording: Mutex<Option<capture::Recording>>,
    pub screentime: Mutex<Counter>,
    keyboard: Mutex<Option<Child>>,
    /// Helpers that should close when we do.
    helpers: Mutex<Vec<Child>>,
    last_battery: Mutex<Option<(u32, bool)>>,
    pub breaks: Mutex<breaks::Breaks>,
    /// Somebody changed the place, so don't wait for the next look.
    pub weather_wanted: AtomicBool,
}

impl App {
    pub fn new() -> App {
        let state = waxwing_proto::state_dir();
        let usage = fs::read_to_string(state.join("usage.json")).unwrap_or_default();
        App {
            hub: Hub::default(),
            settings: Mutex::new(Settings::new(waxwing_proto::config_dir().join("waxwing.toml"))),
            world: Mutex::new(World::default()),
            version: Mutex::new(niri::version()),
            clipboard: Mutex::new(Clipboard::new(state.join("clipboard"))),
            clipboard_private: AtomicBool::new(false),
            clipboard_watcher: Mutex::new(None),
            wallpaper: Mutex::new(Wallpaper::default()),
            scratchpad: Mutex::new(Vec::new()),
            usage: Mutex::new(serde_json::from_str(&usage).unwrap_or_default()),
            sensor_watchers: AtomicUsize::new(0),
            caffeine: Mutex::new(None),
            nightlight: Mutex::new(None),
            timer: Mutex::new(None),
            trial: Mutex::new(None),
            locked: Mutex::new(false),
            lock_changed: Condvar::new(),
            look_before: Mutex::new(Vec::new()),
            last_dark: Mutex::new(None),
            last_hour: AtomicUsize::new(kdl::hour()),
            windows: Mutex::new(Memory::default()),
            recording: Mutex::new(None),
            screentime: Mutex::new(Counter::default()),
            keyboard: Mutex::new(None),
            helpers: Mutex::new(Vec::new()),
            last_battery: Mutex::new(None),
            breaks: Mutex::new(breaks::Breaks::default()),
            weather_wanted: AtomicBool::new(true),
        }
    }

    /// Sends out all the starting values.
    pub fn publish_everything(&self) {
        let (major, minor) = *self.version.lock().unwrap();
        self.hub.publish("hello", json!({
            "protocol": waxwing_proto::PROTOCOL,
            "version": env!("CARGO_PKG_VERSION"),
            "niri": [major, minor],
            "share": waxwing_proto::share_dir().to_string_lossy(),
        }));
        self.hub.publish("clipboard_private", json!(false));
        self.hub.publish("caffeine", json!(false));
        self.hub.publish("nightlight", json!(false));
        self.hub.publish("timer", Value::Null);
        self.hub.publish("scratchpad", json!([]));
        self.hub.publish("sticky", json!([]));
        self.hub.publish("recording", Value::Null);
        self.hub.publish("updates", Value::Null);
        self.hub.publish("drives", json!([]));
        self.hub.publish("hotspot", Value::Null);
        self.hub.publish("keyboard", json!(false));
        self.hub.publish("game_mode", json!(gamemode::is_on()));
        self.hub.publish("picked", json!(capture::picked_colours()));
        self.hub.publish("brightness", brightness());
        self.hub.publish("weather", Value::Null);
        self.hub.publish("automations", json!([]));
        todo::publish(self);
        focus::publish(self);
        self.publish_settings();
        self.publish_clipboard();
        self.hub.publish("niri", self.world.lock().unwrap().to_json());
    }

    fn publish_settings(&self) {
        let settings = self.settings.lock().unwrap();
        self.hub.publish("config", settings.all());
        self.hub.publish("config_info", json!({ "changed": settings.changed_keys(), "problems": settings.problems }));
    }

    pub fn publish_clipboard(&self) {
        self.hub.publish("clipboard", Value::Array(self.clipboard.lock().unwrap().items.clone()));
    }

    // -------------------------------------------------------- reacting to changes

    /// Call this after settings changed. It works out what needs redoing by
    /// comparing with the values from before.
    pub fn settings_changed(&self, before: &Value) {
        self.publish_settings();
        let now = self.settings.lock().unwrap().all();
        let changed = |start: &str| {
            now.as_object().is_some_and(|map| map.iter().any(|(key, value)| key.starts_with(start) && before[key] != *value))
        };
        if changed("colour.") || changed("wallpaper.path") || changed("wallpaper.light_path") {
            self.update_colours();
        }
        if changed("wallpaper.") || changed("colour.mode") {
            self.show_wallpaper(true);
        }
        if changed("windows.") || changed("input.") || changed("look.") || changed("lock.on_lid_close") || changed("displays.") {
            if let Err(problem) = self.write_niri_config() {
                self.hub.event("error", json!({ "text": problem }));
            }
        }
        if changed("nightlight.on") {
            let on = now["nightlight.on"] == true;
            self.set_nightlight(on);
        } else if changed("nightlight.") && self.nightlight.lock().unwrap().is_some() {
            self.set_nightlight(false);
            self.set_nightlight(true);
        }
        if changed("clipboard.on") {
            self.watch_clipboard();
        }
        if changed("todo.") {
            todo::publish(self);
        }
        if changed("weather.") && !changed("weather.units") {
            // Going online can take a while.
            self.weather_wanted.store(true, Ordering::Relaxed);
        }
        if changed("calendar.") {
            self.hub.event("calendar_changed", Value::Null);
        }
        if changed("look.icon_theme") || changed("look.cursor") {
            self.tell_apps_theme();
        }
    }

    /// Tells other programs about the cursor and the icons. niri shows our
    /// cursor, but some apps (GTK 3, like Firefox) draw their own.
    pub fn tell_apps_theme(&self) {
        let (cursor, size, icons) = {
            let settings = self.settings.lock().unwrap();
            (settings.text("look.cursor_theme"), settings.number("look.cursor_size"), settings.text("look.icon_theme"))
        };
        desktop::tell("cursor-size", if cursor.is_empty() { None } else { Some(size.to_string()) });
        desktop::tell("cursor-theme", Some(cursor).filter(|name| !name.is_empty()));
        desktop::tell("icon-theme", Some(icons).filter(|name| !name.is_empty()));
    }

    pub fn change_setting(&self, key: &str, value: &Value) -> Result<(), String> {
        let before = self.settings.lock().unwrap().all();
        self.settings.lock().unwrap().set(key, value)?;
        self.settings_changed(&before);
        Ok(())
    }

    /// Sets it back to an old value. If that's the normal one, it's taken out
    /// of the file.
    pub fn put_back(&self, key: &str, old: &Value) {
        let before = self.settings.lock().unwrap().all();
        let result = self.settings.lock().unwrap().change(key, old);
        match result {
            Ok(()) => self.settings_changed(&before),
            Err(problem) => util::log(&problem),
        }
    }

    pub fn reset_setting(&self, key: &str) -> Result<(), String> {
        let before = self.settings.lock().unwrap().all();
        self.settings.lock().unwrap().reset(key)?;
        self.settings_changed(&before);
        Ok(())
    }

    /// Reads the settings file again, for when somebody edits it by hand.
    pub fn reload_settings(&self) {
        let before = self.settings.lock().unwrap().all();
        self.settings.lock().unwrap().load();
        self.settings_changed(&before);
    }

    // -------------------------------------------------------------- niri's config

    pub fn write_niri_config(&self) -> Result<(), String> {
        let version = *self.version.lock().unwrap();
        let outputs = self.hub.get("outputs");
        let connected: Vec<String> = outputs.as_object().map(|map| map.keys().cloned().collect()).unwrap_or_default();
        let settings = self.settings.lock().unwrap();
        let mut files = vec![
            ("base.kdl", kdl::base(&settings, version)),
            ("binds.kdl", kdl::binds(&settings, version)),
            ("shortcuts.kdl", kdl::shortcuts(&settings)),
            ("rules.kdl", kdl::rules(&settings)),
        ];
        // Before niri is running we don't know the monitors, so leave that file alone.
        if !connected.is_empty() && self.trial.lock().unwrap().is_none() {
            files.push(("outputs.kdl", kdl::outputs(&settings, &connected)));
        }
        let colours = self.hub.get("palette");
        if !colours.is_null() {
            files.push(("palette.kdl", kdl::palette(&settings, &colours)));
        }
        drop(settings);
        kdl::save(&files)
    }

    // ------------------------------------------------------------------- colours

    pub fn is_dark(&self) -> bool {
        let settings = self.settings.lock().unwrap();
        match settings.text("colour.mode").as_str() {
            "light" => return false,
            "dark" => return true,
            _ => {}
        }
        let now = Local::now();
        let hour = now.hour() as f64 + now.minute() as f64 / 60.0;
        let (latitude, longitude) = (settings.number("colour.latitude"), settings.number("colour.longitude"));
        if latitude != 0.0 || longitude != 0.0 {
            if let Some((rise, set)) = sun::rise_and_set(now.ordinal(), latitude, longitude) {
                let offset = now.offset().fix().local_minus_utc() as f64 / 3600.0;
                let (rise, set) = ((rise + offset).rem_euclid(24.0), (set + offset).rem_euclid(24.0));
                return !between(hour, rise, set);
            }
        }
        let time = |key: &str, other: f64| {
            NaiveTime::parse_from_str(&settings.text(key), "%H:%M").map(|t| t.hour() as f64 + t.minute() as f64 / 60.0).unwrap_or(other)
        };
        !between(hour, time("colour.sunrise", 7.0), time("colour.sunset", 18.5))
    }

    /// The picture that should be showing now.
    pub fn current_wallpaper(&self) -> String {
        let dark = self.is_dark();
        let settings = self.settings.lock().unwrap();
        let light = settings.text("wallpaper.light_path");
        let path = if !dark && !light.is_empty() { light } else { settings.text("wallpaper.path") };
        let path = util::expand(&path);
        if path.is_file() { path.to_string_lossy().to_string() } else { wallpaper::default_picture() }
    }

    /// Works out the palette and gives it to everything.
    pub fn update_colours(&self) {
        let dark = self.is_dark();
        *self.last_dark.lock().unwrap() = Some(dark);
        let picture = self.current_wallpaper();
        let (source, picked, ready, swatch, pinned, options, enabled) = {
            let settings = self.settings.lock().unwrap();
            (
                settings.text("colour.source"),
                settings.text("colour.picked"),
                settings.text("colour.palette"),
                settings.number("colour.swatch") as usize,
                settings.flag("colour.pinned"),
                palette::Options { dark, strength: settings.number("colour.strength"), high_contrast: settings.flag("colour.high_contrast") },
                settings.list("colour.apps"),
            )
        };

        let pin_file = waxwing_proto::state_dir().join("pinned-wallpaper");
        let result = match source.as_str() {
            "picked" => palette::from_color(&picked, &options),
            "palette" => {
                let all: Vec<Value> = ready_palettes();
                all.iter().find(|p| p["id"] == ready.as_str()).map(palette::from_ready).ok_or(format!("There's no palette called {ready}."))
            }
            _ => {
                // "Keep these colours" means use the picture from when it was switched on.
                let mut from = picture.clone();
                if pinned {
                    match fs::read_to_string(&pin_file) {
                        Ok(old) if PathBuf::from(&old).is_file() => from = old,
                        _ => {
                            util::write_atomic(&pin_file, picture.as_bytes()).ok();
                        }
                    }
                } else {
                    fs::remove_file(&pin_file).ok();
                }
                palette::from_wallpaper(&PathBuf::from(from), swatch, &options)
            }
        };
        let colours = match result {
            Ok(colours) => colours,
            Err(problem) => {
                self.hub.event("error", json!({ "text": problem }));
                // Keep the old colours. On the very first start use our own.
                if !self.hub.get("palette").is_null() {
                    return;
                }
                palette::from_ready(&ready_palettes()[usize::from(!dark)])
            }
        };
        self.hub.publish("palette", colours.clone());
        if enabled.iter().any(|name| name == "niri") {
            let text = kdl::palette(&self.settings.lock().unwrap(), &colours);
            if let Err(problem) = kdl::save(&[("palette.kdl", text)]) {
                util::log(&problem);
            }
        }
        // Other apps can take a moment, so don't make anyone wait.
        std::thread::spawn(move || templates::apply(&enabled, &colours));
        self.run_hooks("palette", &[]);
    }

    pub fn show_wallpaper(&self, animate: bool) {
        let path = self.current_wallpaper();
        let (fill, monitors, animate, ours) = {
            let settings = self.settings.lock().unwrap();
            (settings.text("wallpaper.fill"), settings.get("wallpaper.monitors"), animate && settings.text("look.motion") != "off", settings.text("wallpaper.program") == "waxwing")
        };
        let name = PathBuf::from(&path).file_stem().unwrap_or_default().to_string_lossy().to_string();
        self.hub.publish("wallpaper", json!({ "path": path, "name": name }));
        if std::env::var("WAYLAND_DISPLAY").is_err() {
            return; // no screen yet
        }
        if let Err(problem) = self.wallpaper.lock().unwrap().show(&path, &fill, &monitors, animate, ours) {
            self.hub.event("error", json!({ "text": problem }));
        }
        self.run_hooks("wallpaper", &[("WAXWING_WALLPAPER", &path)]);
    }

    pub fn next_wallpaper(&self) -> Result<(), String> {
        let folders = self.settings.lock().unwrap().list("wallpaper.folders");
        let all = wallpaper::list(&folders);
        let current = self.current_wallpaper();
        let place = all.iter().position(|item| item["path"] == current.as_str());
        let mut next = place.map(|p| (p + 1) % all.len().max(1)).unwrap_or(0);
        if self.settings.lock().unwrap().flag("wallpaper.shuffle") && all.len() > 1 {
            // Any picture, except the one that's up now.
            next = util::now() as usize % all.len();
            if Some(next) == place {
                next = (next + 1) % all.len();
            }
        }
        let path = all.get(next).and_then(|item| item["path"].as_str()).ok_or("There aren't any wallpapers to switch to.")?;
        self.change_setting("wallpaper.path", &json!(path))
    }

    // ---------------------------------------------------------------------- locking

    pub fn lock_screen(&self) {
        // The command line tool checks that unlocking will work first.
        util::start("waxwing", &["lock"]);
    }

    /// The lock screen calls this when it covers everything, and when it's gone.
    pub fn set_locked(&self, locked: bool) {
        *self.locked.lock().unwrap() = locked;
        self.lock_changed.notify_all();
        self.hub.publish("locked", json!(locked));
        self.run_hooks(if locked { "lock" } else { "unlock" }, &[]);
    }

    pub fn wait_until_locked(&self, longest: Duration) -> bool {
        let guard = self.locked.lock().unwrap();
        let (guard, _) = self.lock_changed.wait_timeout_while(guard, longest, |locked| !*locked).unwrap();
        *guard
    }

    pub fn is_locked(&self) -> bool {
        *self.locked.lock().unwrap()
    }

    // ------------------------------------------------------ night light and caffeine

    pub fn set_nightlight(&self, on: bool) {
        let mut running = self.nightlight.lock().unwrap();
        if let Some(mut old) = running.take() {
            old.kill().ok();
            old.wait().ok();
        }
        if on {
            let warmth = self.settings.lock().unwrap().number("nightlight.temperature").to_string();
            // gammastep keeps the screen warm for as long as it runs.
            match quiet("gammastep", &["-m", "wayland", "-P", "-O", &warmth]) {
                Some(child) => *running = Some(child),
                None => self.hub.event("error", json!({ "text": "Night light needs gammastep. Install it and try again." })),
            }
        }
        self.hub.publish("nightlight", json!(running.is_some()));
    }

    pub fn set_caffeine(&self, on: Option<bool>) {
        let mut running = self.caffeine.lock().unwrap();
        let on = on.unwrap_or(running.is_none());
        if let Some(mut old) = running.take() {
            old.kill().ok();
            old.wait().ok();
        }
        if on {
            // This stops the computer sleeping. The shell also stops its own idle timers.
            *running = quiet("systemd-inhibit", &["--what=idle:sleep", "--who=Waxwing", "--why=Keep awake is on", "sleep", "infinity"])
                .or(quiet("sleep", &["infinity"]));
        }
        self.hub.publish("caffeine", json!(running.is_some()));
    }

    // --------------------------------------------------------------------- clipboard

    /// Starts or stops watching the clipboard.
    pub fn watch_clipboard(&self) {
        let mut watcher = self.clipboard_watcher.lock().unwrap();
        if let Some(mut old) = watcher.take() {
            old.kill().ok();
            old.wait().ok();
        }
        let on = self.settings.lock().unwrap().flag("clipboard.on");
        if on && std::env::var("WAYLAND_DISPLAY").is_ok() {
            *watcher = quiet("wl-paste", &["--watch", "waxwing", "clipboard-store"]);
        }
    }

    pub fn focused_window(&self) -> Option<u64> {
        let world = self.world.lock().unwrap();
        world.windows.iter().find(|w| w["is_focused"] == true).and_then(|w| w["id"].as_u64())
    }

    /// niri always keeps an empty workspace at the end. This is its id.
    pub fn empty_workspace(&self) -> Result<Value, String> {
        let world = self.world.lock().unwrap();
        let here = world.workspaces.iter().find(|w| w["is_focused"] == true).map(|w| w["output"].clone());
        let last = world.workspaces.iter().filter(|w| Some(&w["output"]) == here.as_ref()).max_by_key(|w| w["idx"].as_u64());
        last.map(|w| w["id"].clone()).ok_or("niri didn't list any workspaces.".into())
    }

    /// Shows or hides the on-screen keyboard.
    pub fn toggle_keyboard(&self) -> Result<(), String> {
        let mut running = self.keyboard.lock().unwrap();
        // It might have been closed in another way.
        let alive = running.as_mut().is_some_and(|child| child.try_wait().is_ok_and(|ended| ended.is_none()));
        if let Some(mut old) = running.take() {
            old.kill().ok();
            old.wait().ok();
        }
        if !alive {
            let known = ["wvkbd-mobintl", "wvkbd-deskintl", "wvkbd", "squeekboard"];
            let name = known.iter().find(|name| util::has_program(name)).ok_or("The on-screen keyboard needs wvkbd. Install it and try again.")?;
            *running = quiet(name, &[]);
        }
        self.hub.publish("keyboard", json!(running.is_some()));
        Ok(())
    }

    pub fn keep_until_stop(&self, child: Child) {
        self.helpers.lock().unwrap().push(child);
    }

    /// Runs your "battery" hooks when it goes past 20, 10 or 5 percent, and
    /// when you plug it in or out.
    pub fn check_battery(&self) {
        let Some((charge, charging)) = power::battery() else { return };
        power::remember(charge, charging);
        let old = self.last_battery.lock().unwrap().replace((charge, charging));
        let Some((before, was_charging)) = old else { return };
        power::full_enough(self, before, charge, charging);
        let crossed = [20, 10, 5].iter().any(|line| before > *line && charge <= *line);
        if crossed || charging != was_charging {
            self.run_hooks("battery", &[("WAXWING_BATTERY", &charge.to_string()), ("WAXWING_CHARGING", if charging { "yes" } else { "no" })]);
        }
    }

    // -------------------------------------------------------------------- scratchpad

    /// niri has no hidden place for windows, so the scratchpad is a normal
    /// workspace with a name. It's only there while it holds a window, and the
    /// bar doesn't show it. You can still reach it with the workspace keys.
    fn make_scratchpad(&self) -> Result<(), String> {
        let world = self.world.lock().unwrap();
        if world.workspaces.iter().any(|w| w["name"] == "scratchpad") {
            return Ok(());
        }
        drop(world);
        let id = self.empty_workspace()?;
        niri::action("SetWorkspaceName", json!({ "name": "scratchpad", "workspace": { "Id": id } }))?;
        Ok(())
    }

    /// Takes the name away when it's empty, and then niri removes it.
    fn tidy_scratchpad(&self) {
        let world = self.world.lock().unwrap();
        let place = world.workspaces.iter().find(|w| w["name"] == "scratchpad").map(|w| w["id"].clone());
        let empty = place.as_ref().is_some_and(|id| !world.windows.iter().any(|w| w["workspace_id"] == *id));
        drop(world);
        if empty {
            niri::action("UnsetWorkspaceName", json!({ "reference": { "Name": "scratchpad" } })).ok();
        }
    }

    pub fn send_to_scratchpad(&self, id: Option<u64>) -> Result<(), String> {
        let id = match id {
            Some(id) => id,
            None => self.focused_window().ok_or("There's no window to send away.")?,
        };
        self.make_scratchpad()?;
        niri::action("MoveWindowToFloating", json!({ "id": id }))?;
        niri::action("MoveWindowToWorkspace", json!({ "window_id": id, "reference": { "Name": "scratchpad" }, "focus": false }))?;
        let mut list = self.scratchpad.lock().unwrap();
        list.retain(|other| *other != id);
        list.push(id);
        self.hub.publish("scratchpad", json!(*list));
        Ok(())
    }

    /// Brings the last window back, or hides it again if it's already here.
    pub fn toggle_scratchpad(&self) -> Result<(), String> {
        let last = *self.scratchpad.lock().unwrap().last().ok_or("The scratchpad is empty. Send a window there first.")?;
        let (window_place, here) = {
            let world = self.world.lock().unwrap();
            let place = world.windows.iter().find(|w| w["id"] == last).map(|w| w["workspace_id"].clone());
            let here = world.workspaces.iter().find(|w| w["is_focused"] == true).cloned();
            (place, here.ok_or("niri didn't say which workspace you're on.")?)
        };
        if window_place.as_ref() == Some(&here["id"]) {
            return self.send_to_scratchpad(Some(last));
        }
        niri::action("MoveWindowToWorkspace", json!({ "window_id": last, "reference": { "Id": here["id"] }, "focus": false }))?;
        niri::action("FocusWindow", json!({ "id": last }))?;
        niri::action("CenterWindow", json!({ "id": last }))?;
        // Give niri a moment to tell us the window moved.
        std::thread::sleep(Duration::from_millis(150));
        self.tidy_scratchpad();
        Ok(())
    }

    /// Focuses an app's window. If it's already focused, goes to its next one.
    pub fn focus_app(&self, app: &str) -> Result<bool, String> {
        let wanted = app.trim_end_matches(".desktop").to_lowercase();
        let world = self.world.lock().unwrap();
        let mut windows: Vec<&Value> = world.windows.iter().filter(|w| same_app(w["app_id"].as_str().unwrap_or(""), &wanted)).collect();
        windows.sort_by_key(|w| w["id"].as_u64());
        if windows.is_empty() {
            return Ok(false);
        }
        let next = match windows.iter().position(|w| w["is_focused"] == true) {
            Some(place) => windows[(place + 1) % windows.len()],
            // Otherwise pick the one that was used last.
            None => windows.iter().max_by_key(|w| w["focus_timestamp"]["secs"].as_u64()).unwrap(),
        };
        let id = next["id"].clone();
        drop(world);
        niri::action("FocusWindow", json!({ "id": id }))?;
        Ok(true)
    }

    // ---------------------------------------------------------------------- monitors

    pub fn update_outputs(&self) {
        if let Ok(answer) = niri::request(&json!("Outputs")) {
            let new = answer["Outputs"].clone();
            let names = |value: &Value| -> Vec<String> { value.as_object().map(|m| m.keys().cloned().collect()).unwrap_or_default() };
            let same = names(&new) == names(&self.hub.get("outputs"));
            self.hub.publish("outputs", new);
            if !same {
                // Different monitors are plugged in, so use the setup saved for them.
                if let Err(problem) = self.write_niri_config() {
                    util::log(&problem);
                }
                self.run_hooks("monitors", &[]);
            }
        }
    }

    pub fn try_outputs(self: &Arc<Self>, monitors: &[Value]) -> Result<(), String> {
        if monitors.iter().all(|monitor| monitor["off"] == true) {
            return Err("At least one monitor has to stay on.".into());
        }
        let file = kdl::folder().join("generated/outputs.kdl");
        let old = fs::read_to_string(&file).unwrap_or_default();
        let text: String = monitors.iter().map(kdl::output).collect();
        kdl::save(&[("outputs.kdl", text)])?;
        let started = Instant::now();
        {
            // When you try a second setup, "before" is still the one from before the first.
            let mut trial = self.trial.lock().unwrap();
            let before = trial.take().map(|trial| trial.before).unwrap_or(old);
            *trial = Some(Trial { before, monitors: monitors.to_vec(), started });
        }
        self.hub.event("undo_outputs", json!({ "seconds": 15 }));

        // If nobody confirms, the new settings might have made the screen
        // unreadable, so go back.
        let app = self.clone();
        std::thread::spawn(move || {
            std::thread::sleep(Duration::from_secs(15));
            // Somebody may have started a newer try, which has its own 15 seconds.
            let mine = app.trial.lock().unwrap().as_ref().is_some_and(|trial| trial.started == started);
            if mine {
                app.revert_outputs();
            }
        });
        Ok(())
    }

    pub fn revert_outputs(&self) {
        if let Some(trial) = self.trial.lock().unwrap().take() {
            kdl::save(&[("outputs.kdl", trial.before)]).ok();
            self.hub.event("outputs_reverted", Value::Null);
        }
    }

    /// Keeps the new monitor setup and remembers it for these monitors.
    pub fn confirm_outputs(&self) -> Result<(), String> {
        let Some(trial) = self.trial.lock().unwrap().take() else {
            return Err("That took too long, so the monitors went back.".into());
        };
        let names = |setup: &Value| -> Vec<String> {
            let mut names: Vec<String> = setup.as_array().cloned().unwrap_or_default().iter().filter_map(|m| m["name"].as_str().map(String::from)).collect();
            names.sort();
            names
        };
        let new = json!(trial.monitors);
        let saved = self.settings.lock().unwrap().get("displays.saved");
        let mut saved = saved.as_array().cloned().unwrap_or_default();
        saved.retain(|setup| names(&setup["monitors"]) != names(&new));
        saved.push(json!({ "monitors": new }));
        self.change_setting("displays.saved", &Value::Array(saved))
    }

    // ------------------------------------------------------------------------- looks

    /// Saves colours, layout and the wallpaper in one file to share.
    pub fn save_look(&self, path: &str) -> Result<(), String> {
        let mut settings = BTreeMap::new();
        {
            let all = self.settings.lock().unwrap();
            for item in &all.schema {
                let key = item["key"].as_str().unwrap_or("");
                if belongs_in_look(key) {
                    settings.insert(key.to_string(), all.get(key));
                }
            }
        }
        let picture = PathBuf::from(self.current_wallpaper());
        let data = fs::read(&picture).map_err(|e| format!("Couldn't read the wallpaper: {e}"))?;
        use base64::Engine;
        let path = util::expand(path);
        let look = json!({
            "waxwing_look": 1,
            "name": path.file_stem().unwrap_or_default().to_string_lossy(),
            "settings": settings,
            "wallpaper": {
                "name": picture.file_name().unwrap_or_default().to_string_lossy(),
                "data": base64::engine::general_purpose::STANDARD.encode(data),
            },
        });
        util::write_atomic(&path, look.to_string().as_bytes())
    }

    fn open_look(path: &str) -> Result<Value, String> {
        let text = fs::read_to_string(util::expand(path)).map_err(|e| format!("Couldn't open that look: {e}"))?;
        let mut look: Value = serde_json::from_str(&text).map_err(|_| "That file isn't a Waxwing look.")?;
        if look["waxwing_look"] != 1 {
            return Err("That file isn't a Waxwing look, or it's from a newer version.".into());
        }
        // Before 0.5 dripping was one of the bar's shapes.
        if look["settings"]["bar.style"] == "drips" {
            look["settings"]["bar.style"] = json!("plain");
            look["settings"]["bar.drips"] = json!(true);
        }
        Ok(look)
    }

    /// What would change if you used this look.
    pub fn read_look(&self, path: &str) -> Result<Value, String> {
        let look = Self::open_look(path)?;
        let settings = self.settings.lock().unwrap();
        let mut changes = Vec::new();
        for (key, to) in look["settings"].as_object().cloned().unwrap_or_default() {
            let from = settings.get(&key);
            if belongs_in_look(&key) && from != to {
                changes.push(json!({ "key": key, "from": from, "to": to }));
            }
        }
        Ok(json!({ "name": look["name"], "changes": changes, "wallpaper": look["wallpaper"]["name"] }))
    }

    pub fn apply_look(&self, path: &str) -> Result<(), String> {
        let look = Self::open_look(path)?;

        // Save the picture under our own folder. Only take the end of the
        // name, so a sneaky "../../" can't put it somewhere else.
        let name = PathBuf::from(look["wallpaper"]["name"].as_str().unwrap_or("look.jpg")).file_name().unwrap_or_default().to_string_lossy().to_string();
        let mut picture = None;
        if let Some(data) = look["wallpaper"]["data"].as_str() {
            use base64::Engine;
            let data = base64::engine::general_purpose::STANDARD.decode(data).map_err(|_| "The picture in that look is damaged.")?;
            image::guess_format(&data).map_err(|_| "The wallpaper in that look isn't a picture.")?;
            let place = waxwing_proto::data_dir().join("looks").join(name);
            util::write_atomic(&place, &data)?;
            picture = Some(place.to_string_lossy().to_string());
        }

        self.use_look(look["settings"].as_object().cloned().unwrap_or_default(), picture)
    }

    /// Changes many settings together, and remembers the old ones for undo.
    fn use_look(&self, changes: serde_json::Map<String, Value>, picture: Option<String>) -> Result<(), String> {
        let before = self.settings.lock().unwrap().all();
        let mut old = BTreeMap::new();
        {
            let mut settings = self.settings.lock().unwrap();
            for (key, value) in changes {
                if belongs_in_look(&key) {
                    old.insert(key.clone(), settings.get(&key));
                    // A look from a newer version might have settings we don't know.
                    if let Err(problem) = settings.change(&key, &value) {
                        util::log(&problem);
                    }
                }
            }
            if let Some(picture) = picture {
                old.insert("wallpaper.path".into(), settings.get("wallpaper.path"));
                settings.set("wallpaper.path", &json!(picture))?;
            }
        }
        {
            let mut steps = self.look_before.lock().unwrap();
            steps.push(old);
            if steps.len() > 20 {
                steps.remove(0);
            }
        }
        self.settings_changed(&before);
        Ok(())
    }

    /// Uses one of the looks that come with Waxwing. They keep your colours
    /// and wallpaper, and they leave out what's on the bar.
    pub fn use_ready_look(&self, id: &str) -> Result<(), String> {
        let looks = ready_looks();
        let look = looks.iter().find(|look| look["id"] == id).ok_or("There's no look with that name.")?;
        let mut changes = serde_json::Map::new();
        // Anything another look changes goes back to normal first, or bits
        // of the last look would stay behind.
        for other in &looks {
            for key in other["settings"].as_object().into_iter().flat_map(|map| map.keys()) {
                changes.insert(key.clone(), self.settings.lock().unwrap().normal(key));
            }
        }
        changes.extend(look["settings"].as_object().cloned().unwrap_or_default());
        self.use_look(changes, None)
    }

    /// Rolls the dice for everything that's only for fun.
    pub fn surprise_look(&self) -> Result<(), String> {
        let mut seed = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|time| time.as_nanos() as u64).unwrap_or(1) | 1;
        let mut dice = |sides: usize| {
            // A simple way to make random numbers, called xorshift.
            seed ^= seed << 13;
            seed ^= seed >> 7;
            seed ^= seed << 17;
            (seed >> 8) as usize % sides
        };
        let mut changes = serde_json::Map::new();
        let keys = ["bar.style", "workspaces.style", "system.style", "clock.style", "windows.open_effect", "windows.close_effect", "wallpaper.transition", "wallpaper.weather", "osd.style", "notifications.arrive"];
        let schema = self.settings.lock().unwrap().schema.clone();
        for key in keys {
            let options = schema.iter().find(|item| item["key"] == key).and_then(|item| item["options"].as_array().cloned()).unwrap_or_default();
            let options: Vec<Value> = options.iter().map(|option| option["value"].clone()).filter(|value| value != "random" && value != "none").collect();
            if !options.is_empty() {
                changes.insert(key.to_string(), options[dice(options.len())].clone());
            }
        }
        changes.insert("look.corners".into(), json!(dice(13) * 2));
        changes.insert("windows.radius".into(), json!(dice(10) * 2));
        changes.insert("colour.swatch".into(), json!(dice(5)));
        changes.insert("windows.border".into(), json!(dice(4) + 1));
        changes.insert("windows.border_angle".into(), json!(dice(24) * 15));
        self.use_look(changes, None)
    }

    pub fn undo_look(&self) -> Result<(), String> {
        let old = self.look_before.lock().unwrap().pop().ok_or("There's no look to undo.")?;
        let before = self.settings.lock().unwrap().all();
        for (key, value) in old {
            self.settings.lock().unwrap().change(&key, &value)?;
        }
        self.settings_changed(&before);
        Ok(())
    }

    // ------------------------------------------------------------------- other things

    /// Runs the user's own commands for something that happened.
    pub fn run_hooks(&self, event: &str, info: &[(&str, &str)]) {
        let hooks = self.settings.lock().unwrap().get("hooks");
        for hook in hooks.as_array().cloned().unwrap_or_default() {
            if hook["on"] != event {
                continue;
            }
            let Some(command) = hook["run"].as_str() else { continue };
            let child = Command::new("sh").arg("-c").arg(command).env("WAXWING_EVENT", event).envs(info.iter().copied()).stdin(Stdio::null()).spawn();
            if let Ok(mut child) = child {
                std::thread::spawn(move || child.wait());
            }
        }
    }

    /// Starts a timer, or stops the one that's running if you give null.
    pub fn start_timer(&self, timer: Value) {
        *self.timer.lock().unwrap() = if timer.is_null() { None } else { Some(timer.clone()) };
        self.hub.publish("timer", timer);
    }

    /// How often to take a break, from the settings.
    pub fn break_plan(&self) -> Option<breaks::Plan> {
        let settings = self.settings.lock().unwrap();
        let number = |key: &str| settings.number(key) as u64;
        settings.flag("breaks.on").then(|| breaks::Plan {
            look_every: number("breaks.minutes") * 60,
            look_for: number("breaks.seconds"),
            stand_every: number("breaks.stand_minutes") * 60,
            stand_for: number("breaks.stand_seconds"),
        })
    }

    /// Gets the forecast if it's time to.
    pub fn check_weather(&self, minutes_since: u64) -> bool {
        let every = self.settings.lock().unwrap().number("weather.minutes") as u64;
        let now = self.weather_wanted.swap(false, Ordering::Relaxed);
        if now || minutes_since >= every {
            forecast::refresh(self);
            return true;
        }
        false
    }

    pub fn calendar(&self) -> Calendar {
        let folder = self.settings.lock().unwrap().text("calendar.folder");
        Calendar { folder: util::expand(&folder), feeds: waxwing_proto::cache_dir().join("calendar-feeds") }
    }

    /// Downloads the calendar links again.
    pub fn refresh_feeds(&self) {
        let feeds = self.settings.lock().unwrap().list("calendar.feeds");
        let folder = waxwing_proto::cache_dir().join("calendar-feeds");
        fs::create_dir_all(&folder).ok();
        let mut wanted = Vec::new();
        for feed in feeds {
            // webcal:// is just https:// with a different name.
            let address = feed.replacen("webcal://", "https://", 1);
            if !address.starts_with("https://") && !address.starts_with("http://") {
                continue;
            }
            let file = folder.join(format!("{}.ics", util::short_hash(address.as_bytes())));
            wanted.push(file.clone());
            let temp = file.with_extension("new");
            let ok = Command::new("curl")
                .args(["-fsSL", "--max-time", "30", "--max-filesize", "20000000", "--proto", "=http,https", "-o"])
                .arg(&temp)
                .arg("--")
                .arg(&address)
                .status()
                .is_ok_and(|status| status.success());
            let good = fs::read_to_string(&temp).is_ok_and(|text| text.contains("BEGIN:VCALENDAR"));
            if ok && good {
                fs::rename(&temp, &file).ok();
            } else {
                fs::remove_file(&temp).ok();
                self.hub.event("error", json!({ "text": format!("Couldn't download the calendar at {address}. The last copy is still used.") }));
            }
        }
        // Forget feeds that were taken out of the settings.
        for entry in fs::read_dir(&folder).into_iter().flatten().flatten() {
            if !wanted.contains(&entry.path()) {
                fs::remove_file(entry.path()).ok();
            }
        }
        self.hub.event("calendar_changed", Value::Null);
    }

    pub fn use_app(&self, id: &str) {
        let mut usage = self.usage.lock().unwrap();
        // Old use slowly counts for less, so new favourites can win.
        for score in usage.values_mut() {
            *score *= 0.98;
        }
        *usage.entry(id.to_string()).or_default() += 1.0;
        usage.retain(|_, score| *score > 0.05);
        util::write_atomic(&waxwing_proto::state_dir().join("usage.json"), json!(*usage).to_string().as_bytes()).ok();
    }

    /// Runs every few seconds: sun, slideshow and night light.
    pub fn check_time(&self) {
        let dark = self.is_dark();
        let changed = self.last_dark.lock().unwrap().is_some_and(|old| old != dark);
        if changed {
            self.update_colours();
            self.show_wallpaper(true);
        }
        // "Surprise me" window animations change every hour.
        let hour = kdl::hour();
        let new_hour = self.last_hour.swap(hour, Ordering::Relaxed) != hour;
        if new_hour && effects::is_random(&self.settings.lock().unwrap()) {
            if let Err(problem) = self.write_niri_config() {
                util::log(&problem);
            }
        }
        let follow = self.settings.lock().unwrap().flag("nightlight.follow_sun");
        if follow {
            let running = self.nightlight.lock().unwrap().is_some();
            // Uses the same sunset as light and dark, even if those are fixed.
            let night = {
                let hour = Local::now().hour();
                if self.settings.lock().unwrap().text("colour.mode") == "sunset" { dark } else { !(7..19).contains(&hour) }
            };
            if night != running {
                self.set_nightlight(night);
            }
        }
    }

    pub fn stop(&self) {
        capture::stop(self).ok();
        self.screentime.lock().unwrap().save();
        for mut child in self.helpers.lock().unwrap().drain(..) {
            child.kill().ok();
            child.wait().ok();
        }
        for child in [&self.caffeine, &self.nightlight, &self.clipboard_watcher, &self.keyboard] {
            if let Some(mut child) = child.lock().unwrap().take() {
                child.kill().ok();
                child.wait().ok();
            }
        }
        self.wallpaper.lock().unwrap().stop();
        desktop::put_back();
    }

    pub fn wants_full_sensors(&self) -> bool {
        self.sensor_watchers.load(Ordering::Relaxed) > 0
    }
}

pub fn ready_palettes() -> Vec<Value> {
    serde_json::from_str(include_str!("../../../data/palettes.json")).unwrap_or_default()
}

/// The looks that come with Waxwing.
pub fn ready_looks() -> Vec<Value> {
    serde_json::from_str(include_str!("../../../data/looks.json")).unwrap_or_default()
}

/// Is this hour between two others? Works past midnight too.
fn between(hour: f64, start: f64, end: f64) -> bool {
    if start <= end { hour >= start && hour < end } else { hour >= start || hour < end }
}

/// Settings that are about how things look. Nothing here can run a command,
/// so a look from a stranger is safe to open.
fn belongs_in_look(key: &str) -> bool {
    let groups = ["look.", "colour.", "workspaces.", "clock.", "osd."];
    let single = [
        "bar.style", "music.style", "bar.drips", "bar.drip", "bar.wax", "bar.margin", "bar.opacity", "bar.text", "bar.spacing", "pins.magnify", "wallpaper.transition", "wallpaper.transition_ms",
        "wallpaper.weather", "wallpaper.weather_amount", "wallpaper.drift", "wallpaper.dim", "windows.open_effect", "windows.close_effect", "windows.border_style",
        "windows.border_angle", "windows.shadow_size", "windows.fade_others", "windows.outer_gap", "notifications.arrive", "notifications.timer", "notifications.width",
        "launcher.width", "launcher.place", "lock.side", "lock.clock_size", "lock.dim", "lock.weather",
        "bar.edge", "bar.height", "bar.left", "bar.center", "bar.right", "bar.title_length", "windows.gaps", "windows.border", "windows.radius", "windows.shadow", "wallpaper.fill", "tokens", "system.style", "system.show", "pins.icon_size", "notifications.corner",
    ];
    // Your location and which of your apps are themed are your own business.
    let private = ["colour.latitude", "colour.longitude", "colour.apps", "colour.pinned", "colour.sunrise", "colour.sunset"];
    !private.contains(&key) && (single.contains(&key) || groups.iter().any(|group| key.starts_with(group)))
}

/// "org.mozilla.firefox" and "firefox" are the same app.
pub fn same_app(window: &str, wanted: &str) -> bool {
    let window = window.to_lowercase();
    window == wanted || window.rsplit('.').next() == Some(wanted) || wanted.rsplit('.').next() == Some(window.as_str())
}

/// Starts a program that keeps running, without its output in our log.
fn quiet(program: &str, args: &[&str]) -> Option<Child> {
    Command::new(program).args(args).stdin(Stdio::null()).stdout(Stdio::null()).stderr(Stdio::null()).spawn().ok()
}

// -------------------------------------------------------------------- brightness

fn backlight() -> Option<PathBuf> {
    fs::read_dir("/sys/class/backlight").ok()?.flatten().map(|entry| entry.path()).next()
}

/// The built-in screen's brightness, or null if there isn't one.
pub fn brightness() -> Value {
    let Some(folder) = backlight() else { return Value::Null };
    let now = util::read_number(&folder.join("brightness")).unwrap_or(0.0);
    let most = util::read_number(&folder.join("max_brightness")).unwrap_or(1.0).max(1.0);
    json!({ "name": folder.file_name().unwrap_or_default().to_string_lossy(), "value": (now / most * 1000.0).round() / 1000.0 })
}

pub fn set_brightness(value: f64) -> Result<Value, String> {
    let folder = backlight().ok_or("This computer has no screen brightness to change.")?;
    let most = util::read_number(&folder.join("max_brightness")).unwrap_or(1.0);
    // Never go all the way to black.
    let raw = (value.clamp(0.01, 1.0) * most).round().max(1.0) as u32;
    let name = folder.file_name().unwrap_or_default().to_string_lossy().to_string();
    // logind can change it without being root.
    let ok = util::output_of("busctl", &["call", "org.freedesktop.login1", "/org/freedesktop/login1/session/auto", "org.freedesktop.login1.Session", "SetBrightness", "ssu", "backlight", &name, &raw.to_string()]).is_some()
        || util::output_of("brightnessctl", &["-d", &name, "set", &raw.to_string()]).is_some()
        || fs::write(folder.join("brightness"), raw.to_string()).is_ok();
    if ok { Ok(brightness()) } else { Err("Couldn't change the brightness. Run waxwing doctor to see why.".into()) }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn hours_past_midnight() {
        assert!(between(23.0, 22.0, 6.0) && between(3.0, 22.0, 6.0) && !between(12.0, 22.0, 6.0));
        assert!(between(12.0, 7.0, 18.5) && !between(19.0, 7.0, 18.5));
    }

    #[test]
    fn looks_never_hold_code_or_private_things() {
        for key in ["hooks", "windows.shortcuts", "widgets.script", "plugins.enabled", "colour.latitude", "calendar.feeds", "automations", "weather.latitude", "weather.place", "todo.file", "launcher.web", "clipboard.on", "pins.apps", "desktop.widgets", "screentime.on"] {
            assert!(!belongs_in_look(key), "{key}");
        }
        assert!(belongs_in_look("bar.left") && belongs_in_look("colour.strength"));
    }

    #[test]
    fn app_names() {
        assert!(same_app("org.mozilla.firefox", "firefox"));
        assert!(same_app("firefox", "org.mozilla.firefox"));
        assert!(!same_app("firefox-dev", "firefox"));
    }
}
