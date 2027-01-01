//! waxwingd: the part of Waxwing that runs in the background.
//!
//! It listens to niri, reads the sensors, works out colours, and keeps the
//! settings. The bar and panels are a separate program that connects here.

mod app;
mod arrange;
mod automations;
mod backup;
mod breaks;
mod calendar;
mod capture;
mod clipboard;
mod commands;
mod cursors;
mod desktop;
mod devices;
mod drives;
mod effects;
mod focus;
mod forecast;
mod gamemode;
mod hub;
mod icons;
mod kdl;
mod network;
mod niri;
mod palette;
mod power;
mod screentime;
mod search;
mod sensors;
mod settings;
mod sleep;
mod store;
mod sun;
mod templates;
mod todo;
mod updates;
mod util;
mod wallpaper;
mod windows;

use app::App;
use serde_json::{json, Value};
use std::io::{BufRead, BufReader, Write};
use std::os::unix::fs::PermissionsExt;
use std::os::unix::net::{UnixListener, UnixStream};
use std::sync::atomic::Ordering;
use std::sync::mpsc::channel;
use std::sync::Arc;
use std::thread;
use std::time::{Duration, Instant};

fn main() {
    util::save_memory();
    let argument = std::env::args().nth(1).unwrap_or_default();
    match argument.as_str() {
        "--version" => {
            println!("waxwingd {}", env!("CARGO_PKG_VERSION"));
            return;
        }
        // waxwing-session runs this so niri has a config before it starts.
        "--write-config" => {
            let app = App::new();
            app.update_colours();
            if let Err(problem) = app.write_niri_config() {
                eprintln!("waxwingd: {problem}");
                std::process::exit(1);
            }
            return;
        }
        "" => {}
        _ => {
            eprintln!("waxwingd runs in the background. Use the waxwing command to talk to it.");
            std::process::exit(2);
        }
    }

    // If somebody answers on the socket, another copy is already running.
    let path = waxwing_proto::socket_path();
    if UnixStream::connect(&path).is_ok() {
        eprintln!("waxwingd is already running.");
        return;
    }
    let folder = waxwing_proto::runtime_dir();
    std::fs::create_dir_all(&folder).expect("couldn't make the runtime folder");
    std::fs::set_permissions(&folder, std::fs::Permissions::from_mode(0o700)).ok();
    std::fs::remove_file(&path).ok();
    let listener = UnixListener::bind(&path).expect("couldn't make the socket");
    std::fs::set_permissions(&path, std::fs::Permissions::from_mode(0o600)).ok();

    let app = Arc::new(App::new());
    app.publish_everything();
    app.update_colours();
    app.show_wallpaper(false);
    if let Err(problem) = app.write_niri_config() {
        util::log(&problem);
    }
    app.watch_clipboard();
    app.tell_apps_theme();
    thread::spawn(store::clean_up);
    if app.settings.lock().unwrap().flag("nightlight.on") {
        app.set_nightlight(true);
    }

    // Each job gets its own thread. They mostly sleep.
    let jobs: [fn(Arc<App>); 8] = [drives::watch, watch_niri, watch_sensors, watch_settings_file, watch_clock, watch_weather, sleep::watch, wait_for_stop];
    for job in jobs {
        let app = app.clone();
        thread::spawn(move || job(app));
    }

    for stream in listener.incoming().flatten() {
        let app = app.clone();
        thread::spawn(move || serve(app, stream));
    }
}

/// Talks to one connected program until it hangs up.
fn serve(app: Arc<App>, stream: UnixStream) {
    let Ok(mut output) = stream.try_clone() else { return };
    // Everything going out passes through this queue, so answers and news
    // can't get mixed up in the middle of a line.
    let (queue, lines) = channel::<String>();
    thread::spawn(move || {
        for line in lines {
            if writeln!(output, "{line}").is_err() {
                break;
            }
        }
    });

    let mut listening = None;
    let mut watching_sensors = false;
    for line in BufReader::new(stream).lines() {
        let Ok(line) = line else { break };
        let Ok(request) = serde_json::from_str::<Value>(&line) else {
            queue.send(json!({ "id": null, "ok": false, "error": "That wasn't JSON." }).to_string()).ok();
            continue;
        };
        let (id, cmd, args) = (request["id"].clone(), request["cmd"].as_str().unwrap_or("").to_string(), request["args"].clone());

        // These two belong to this connection. The rest are in commands.rs.
        if cmd == "listen" {
            if listening.is_none() {
                listening = Some(app.hub.listen(queue.clone()));
            }
            queue.send(json!({ "id": id, "ok": true, "data": null }).to_string()).ok();
            continue;
        }
        if cmd == "sensors.watch" {
            let on = args["on"].as_bool().unwrap_or(true);
            if on != watching_sensors {
                watching_sensors = on;
                if on {
                    app.sensor_watchers.fetch_add(1, Ordering::Relaxed);
                } else {
                    app.sensor_watchers.fetch_sub(1, Ordering::Relaxed);
                }
            }
            queue.send(json!({ "id": id, "ok": true, "data": null }).to_string()).ok();
            continue;
        }

        // Some commands wait for the user, so run each one on its own.
        let (app, queue) = (app.clone(), queue.clone());
        thread::spawn(move || {
            let answer = match commands::run(&app, &cmd, &args) {
                Ok(data) => json!({ "id": id, "ok": true, "data": data }),
                Err(error) => json!({ "id": id, "ok": false, "error": error }),
            };
            queue.send(answer.to_string()).ok();
        });
    }
    if watching_sensors {
        app.sensor_watchers.fetch_sub(1, Ordering::Relaxed);
    }
    if let Some(id) = listening {
        app.hub.forget(id);
    }
}

/// Closes the programs we started, then leaves.
fn close(app: &App) -> ! {
    app.stop();
    std::fs::remove_file(waxwing_proto::socket_path()).ok();
    std::process::exit(0);
}

/// Waits until somebody asks us to stop, like systemd or `waxwing stop`.
fn wait_for_stop(app: Arc<App>) {
    use signal_hook::consts::{SIGHUP, SIGINT, SIGTERM};
    let Ok(mut signals) = signal_hook::iterator::Signals::new([SIGTERM, SIGINT, SIGHUP]) else { return };
    if signals.forever().next().is_some() {
        close(&app);
    }
}

/// Follows niri, and leaves when niri does.
fn watch_niri(app: Arc<App>) {
    app.update_outputs();
    let mut worked = false;
    let mut tries = 0;
    // niri may still be starting, or may have dropped us while the computer
    // was very busy. So try for a while before giving up.
    while tries < 20 {
        let result = niri::watch(|event| {
            worked = true;
            tries = 0;
            handle_event(&app, event);
        });
        if std::env::var("NIRI_SOCKET").is_err() {
            if let Err(problem) = result {
                util::log(&problem);
            }
            break;
        }
        // Once it has worked, a few seconds is enough to know it's gone.
        tries += if worked { 4 } else { 1 };
        thread::sleep(Duration::from_millis(500));
    }
    if worked {
        util::log("niri closed, so I'm stopping too.");
        close(&app);
    }
    util::log("Running without niri.");
}

fn handle_event(app: &Arc<App>, event: &Value) {
    if let Some(saved) = event.get("ScreenshotCaptured") {
        if saved["path"].is_string() {
            app.hub.event("screenshot", saved.clone());
        }
        return;
    }
    app.windows.lock().unwrap().before(event);
    let (known, world, open_windows) = {
        let mut world = app.world.lock().unwrap();
        let known = world.apply(event);
        let ids: Vec<u64> = world.windows.iter().filter_map(|w| w["id"].as_u64()).collect();
        (known, world.to_json(), ids)
    };
    if !known {
        return;
    }
    app.hub.publish("niri", world);
    windows::after(app, event);
    if event.get("WindowClosed").is_some() {
        let mut list = app.scratchpad.lock().unwrap();
        list.retain(|id| open_windows.contains(id));
        app.hub.publish("scratchpad", json!(*list));
    }
    // Workspaces change when a monitor is plugged in, and a config reload
    // can change scales, so look at the monitors again then.
    if event.get("WorkspacesChanged").is_some() || event.get("ConfigLoaded").is_some() {
        let app = app.clone();
        thread::spawn(move || app.update_outputs());
    }
    if event.get("WorkspaceActivated").is_some() {
        app.run_hooks("workspace", &[]);
    }
}

fn watch_sensors(app: Arc<App>) {
    let mut sensors = sensors::Sensors::new("/");
    sensors.read(true);
    let mut last_disks = Value::Null;
    let mut count = 0u64;
    loop {
        // Nobody can see the numbers while the screen is locked.
        if app.is_locked() || app.hub.listener_count() == 0 {
            thread::sleep(Duration::from_secs(1));
            continue;
        }
        let full = app.wants_full_sensors();
        let mut data = sensors.read(full);
        // Free space changes slowly and running df isn't free, so only look
        // every so often.
        if count % 30 == 0 || last_disks.is_null() {
            last_disks = json!(sensors::disk_use());
        }
        data["disk"] = last_disks.clone();
        if full {
            data["top"] = json!(sensors.top_processes(8));
        }
        app.hub.publish("sensors", data);
        count += 1;

        // Wait, but wake up early if the panel opens.
        let wait = if full { 1.0 } else { app.settings.lock().unwrap().number("system.interval") };
        let started = Instant::now();
        while started.elapsed().as_secs_f64() < wait && (full || !app.wants_full_sensors()) {
            thread::sleep(Duration::from_millis(200));
        }
    }
}

/// Reloads the settings when somebody saves the file in an editor.
fn watch_settings_file(app: Arc<App>) {
    use notify::Watcher;
    let folder = waxwing_proto::config_dir();
    std::fs::create_dir_all(&folder).ok();
    let (sender, receiver) = channel();
    let Ok(mut watcher) = notify::recommended_watcher(sender) else { return };
    // Watch the folder, because most editors replace the file with a new one.
    if watcher.watch(&folder, notify::RecursiveMode::NonRecursive).is_err() {
        return;
    }
    let file = folder.join("waxwing.toml");
    while let Ok(event) = receiver.recv() {
        let ours = event.is_ok_and(|event| {
            !event.kind.is_access() && event.paths.iter().any(|path| path == &file)
        });
        if !ours {
            continue;
        }
        // Editors save in a few steps. Wait for them to finish.
        thread::sleep(Duration::from_millis(80));
        while receiver.try_recv().is_ok() {}
        app.reload_settings();
    }
}

/// Timers, reminders, sunset, slideshow and calendar downloads.
fn watch_clock(app: Arc<App>) {
    let mut last_minute = 0;
    let mut last_slide = Instant::now();
    let mut last_feeds: Option<Instant> = None;
    let mut last_updates: Option<Instant> = None;
    let mut reminded: Vec<String> = Vec::new();
    let mut told: Vec<String> = Vec::new();
    let mut counting = app.settings.lock().unwrap().flag("screentime.on");
    loop {
        thread::sleep(Duration::from_secs(1));
        let now = util::now();

        let finished = {
            let mut timer = app.timer.lock().unwrap();
            let over = timer.as_ref().is_some_and(|timer| timer["ends"].as_u64().unwrap_or(0) <= now);
            if over { timer.take() } else { None }
        };
        if let Some(timer) = finished {
            app.hub.publish("timer", Value::Null);
            app.hub.event("timer_done", timer.clone());
            focus::finished(&app, &timer);
        }

        // Time for a break? Only count when you're really here.
        let here = !app.is_locked() && app.hub.get("idle") != true;
        match app.break_plan() {
            Some(plan) => {
                let due = app.breaks.lock().unwrap().tick(plan, here);
                if let Some((kind, seconds)) = due {
                    app.hub.event("break", json!({ "kind": kind, "seconds": seconds }));
                }
            }
            None => app.breaks.lock().unwrap().forget(),
        }
        if now % 3 == 0 {
            automations::check(&app);
        }

        // Count the app you're using, but not while you're away.
        if counting && !app.is_locked() && app.hub.get("idle") != true {
            let world = app.world.lock().unwrap();
            let name = world.windows.iter().find(|w| w["is_focused"] == true).and_then(|w| w["app_id"].as_str()).unwrap_or("").to_string();
            drop(world);
            app.screentime.lock().unwrap().tick(&name);
        }

        if now / 60 == last_minute {
            continue;
        }
        last_minute = now / 60;
        app.check_time();
        app.check_battery();
        todo::check(&app, &mut told);
        app.screentime.lock().unwrap().save();
        let (look_for_updates, hours) = {
            let settings = app.settings.lock().unwrap();
            counting = settings.flag("screentime.on");
            (settings.flag("updates.check"), settings.number("updates.hours"))
        };
        if look_for_updates && last_updates.is_none_or(|time| time.elapsed().as_secs_f64() > hours * 3600.0) {
            last_updates = Some(Instant::now());
            updates::check_later(&app);
        }

        let (slideshow, minutes, remind, has_feeds) = {
            let settings = app.settings.lock().unwrap();
            (settings.flag("wallpaper.slideshow"), settings.number("wallpaper.slideshow_minutes"), settings.number("calendar.remind_minutes") as i64, !settings.list("calendar.feeds").is_empty())
        };
        if slideshow && last_slide.elapsed().as_secs_f64() >= minutes * 60.0 - 5.0 {
            last_slide = Instant::now();
            app.next_wallpaper().ok();
        }
        if has_feeds && last_feeds.is_none_or(|time| time.elapsed() > Duration::from_secs(3600)) {
            last_feeds = Some(Instant::now());
            app.refresh_feeds();
        }
        if remind > 0 {
            let time = chrono::Local::now().naive_local();
            let soon = time + chrono::Duration::minutes(remind);
            for event in app.calendar().between(time.date(), soon.date()) {
                let name = format!("{}{}", event.file.display(), event.start);
                if !event.all_day && event.start > time && event.start <= soon && !reminded.contains(&name) {
                    reminded.push(name);
                    app.hub.event("reminder", event.to_json());
                }
            }
        }
    }
}

/// Gets the forecast now and then, if that's turned on.
fn watch_weather(app: Arc<App>) {
    let mut last = Instant::now();
    loop {
        if app.check_weather(last.elapsed().as_secs() / 60) {
            last = Instant::now();
        }
        thread::sleep(Duration::from_secs(1));
    }
}
