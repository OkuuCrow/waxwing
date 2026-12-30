//! Every command from docs/protocol.md.

use crate::app::{self, App};
use crate::{calendar, clipboard, kdl, niri, palette, search, templates, util, wallpaper};
use chrono::{Local, NaiveDate};
use serde_json::{json, Value};
use std::fs;
use std::path::PathBuf;
use std::process::{Command, Stdio};
use std::sync::atomic::Ordering;
use std::sync::Arc;

type Answer = Result<Value, String>;

/// Most commands have nothing to say when they worked.
fn done(result: Result<(), String>) -> Answer {
    result.map(|_| Value::Null)
}

fn date(value: &Value) -> Option<NaiveDate> {
    NaiveDate::parse_from_str(value.as_str()?, "%Y-%m-%d").ok()
}

pub fn run(app: &Arc<App>, cmd: &str, args: &Value) -> Answer {
    let text = |name: &str| args[name].as_str().unwrap_or("").to_string();
    let flag = |name: &str| args[name].as_bool();

    match cmd {
        // ---- Settings
        "get" => match args["key"].as_str() {
            Some(key) => {
                let settings = app.settings.lock().unwrap();
                if !settings.schema.iter().any(|item| item["key"] == key) {
                    return Err(format!("There's no setting called {key}."));
                }
                Ok(settings.get(key))
            }
            None => Ok(app.settings.lock().unwrap().all()),
        },
        "set" => done(app.change_setting(&text("key"), &args["value"])),
        "reset" => done(app.reset_setting(&text("key"))),
        "schema" => Ok(Value::Array(app.settings.lock().unwrap().schema.clone())),
        "reload" => {
            app.reload_settings();
            let problems = app.settings.lock().unwrap().problems.clone();
            if problems.is_empty() { Ok(Value::Null) } else { Err(problems.join("\n")) }
        }
        "shell" => {
            if app.hub.listener_count() == 0 {
                return Err("The bar and panels aren't running. Start them with: waxwing start".into());
            }
            app.hub.event("shell", json!({ "action": args["action"], "args": args["args"] }));
            Ok(Value::Null)
        }

        // ---- Colours
        "palettes" => Ok(Value::Array(app::ready_palettes())),
        "colour.pick" => {
            let answer = niri::request(&json!("PickColor"))?;
            let parts = &answer["PickedColor"]["rgb"];
            if parts.is_null() {
                return Err("No colour was picked.".into());
            }
            let part = |i: usize| (parts[i].as_f64().unwrap_or(0.0) * 255.0).round() as u8;
            let hex = format!("#{:02x}{:02x}{:02x}", part(0), part(1), part(2));
            copy_text(&hex)?;
            Ok(json!(hex))
        }
        "colour.from" => {
            palette::from_hex(&text("hex")).ok_or("Write the colour like #c8515f.")?;
            app.change_setting("colour.picked", &args["hex"])?;
            done(app.change_setting("colour.source", &json!("picked")))
        }
        "apps.list" => Ok(templates::list(&app.settings.lock().unwrap().list("colour.apps"))),
        "apps.connect" => {
            let id = text("id");
            let mut on = app.settings.lock().unwrap().list("colour.apps");
            if !on.contains(&id) {
                on.push(id.clone());
                app.change_setting("colour.apps", &json!(on))?;
            }
            // Make sure the file is there before pointing the app at it.
            templates::apply(std::slice::from_ref(&id), &app.hub.get("palette"));
            templates::connect(&id).map(|note| json!(note))
        }

        // ---- Wallpaper
        "wallpaper.list" => Ok(Value::Array(wallpaper::list(&app.settings.lock().unwrap().list("wallpaper.folders")))),
        "wallpaper.preview" => wallpaper::preview(&text("path")).map(|path| json!(path)),
        "wallpaper.next" => done(app.next_wallpaper()),
        "wallpaper.set" => {
            let path = util::expand(&text("path"));
            let path = fs::canonicalize(&path).map_err(|_| format!("There's no file at {}.", path.display()))?;
            image::image_dimensions(&path).map_err(|_| format!("{} isn't a picture I can use. Try a jpg, png or webp.", path.display()))?;
            let path = json!(path.to_string_lossy());
            match args["monitor"].as_str().filter(|name| !name.is_empty()) {
                Some(monitor) => {
                    let mut table = app.settings.lock().unwrap().get("wallpaper.monitors");
                    table[monitor] = path;
                    done(app.change_setting("wallpaper.monitors", &table))
                }
                None => done(app.change_setting("wallpaper.path", &path)),
            }
        }

        // ---- Launcher
        "search" => Ok(Value::Array(search_all(app, &text("text")))),
        "emoji" => Ok(Value::Array(search::emoji(&text("text"), 60))),
        "usage" => Ok(json!(*app.usage.lock().unwrap())),
        "usage.add" => {
            app.use_app(&text("id"));
            Ok(Value::Null)
        }
        "usage.clear" => {
            app.usage.lock().unwrap().clear();
            fs::remove_file(waxwing_proto::state_dir().join("usage.json")).ok();
            Ok(Value::Null)
        }

        // ---- Clipboard
        "clipboard.store" => {
            if app.clipboard_private.load(Ordering::Relaxed) {
                return Ok(Value::Null);
            }
            let (keep, days, images) = {
                let settings = app.settings.lock().unwrap();
                (settings.number("clipboard.keep") as usize, settings.number("clipboard.clear_days") as u64, settings.flag("clipboard.images"))
            };
            let kind = text("kind");
            if kind == "image" && !images {
                return Ok(Value::Null);
            }
            let data = fs::read(text("file")).map_err(|e| e.to_string())?;
            {
                let mut clipboard = app.clipboard.lock().unwrap();
                clipboard.store(&kind, &data, keep)?;
                clipboard.tidy(keep, days);
            }
            app.publish_clipboard();
            Ok(Value::Null)
        }
        "clipboard.copy" => {
            let (file, kind) = app.clipboard.lock().unwrap().file(&text("id")).ok_or("That one is gone.")?;
            let data = fs::read(file).map_err(|_| "That one is gone.")?;
            done(copy(&data, if kind == "image" { Some(image_type(&data)) } else { None }))
        }
        "clipboard.pin" => change_clipboard(app, |clipboard| clipboard.pin(&text("id"), flag("pinned").unwrap_or(true))),
        "clipboard.delete" => change_clipboard(app, |clipboard| clipboard.delete(&text("id"))),
        "clipboard.clear" => change_clipboard(app, |clipboard| clipboard.clear()),
        "clipboard.private" => {
            let on = flag("on").unwrap_or(!app.clipboard_private.load(Ordering::Relaxed));
            app.clipboard_private.store(on, Ordering::Relaxed);
            app.hub.publish("clipboard_private", json!(on));
            Ok(json!(on))
        }
        "copy" => done(copy_text(&text("text"))),

        // ---- Calendar and timers
        "calendar.events" => {
            let from = date(&args["from"]).ok_or("Write dates like 2026-12-30.")?;
            let to = date(&args["to"]).unwrap_or(from);
            Ok(Value::Array(app.calendar().between(from, to).iter().map(|event| event.to_json()).collect()))
        }
        "calendar.understand" => {
            calendar::understand(&text("text"), Local::now().naive_local(), date(&args["day"])).map(|event| event.to_json())
        }
        "calendar.add" => {
            let event = calendar::understand(&text("text"), Local::now().naive_local(), date(&args["day"]))?;
            app.calendar().add(&event)?;
            app.hub.event("calendar_changed", Value::Null);
            Ok(event.to_json())
        }
        "calendar.delete" => {
            app.calendar().delete(&text("file"))?;
            app.hub.event("calendar_changed", Value::Null);
            Ok(Value::Null)
        }
        "calendar.jump" => Ok(json!(calendar::jump(&text("text"), Local::now().date_naive()).map(|day| day.to_string()))),
        "calendar.clocks" => {
            let zones = app.settings.lock().unwrap().list("calendar.world_clocks");
            let offset = args["offset"].as_i64().unwrap_or(0);
            Ok(Value::Array(zones.iter().filter_map(|zone| calendar::world_clock(zone, offset)).collect()))
        }
        "calendar.refresh" => {
            let app = app.clone();
            std::thread::spawn(move || app.refresh_feeds());
            Ok(Value::Null)
        }
        "timer.start" => {
            let seconds = args["seconds"].as_u64().filter(|s| (1..=864000).contains(s)).ok_or("A timer needs a length.")?;
            let kind = if text("kind") == "focus" { "focus" } else { "timer" };
            let timer = json!({ "kind": kind, "length": seconds, "ends": util::now() + seconds, "label": text("label") });
            *app.timer.lock().unwrap() = Some(timer.clone());
            app.hub.publish("timer", timer);
            Ok(Value::Null)
        }
        "timer.stop" => {
            *app.timer.lock().unwrap() = None;
            app.hub.publish("timer", Value::Null);
            Ok(Value::Null)
        }

        // ---- Windows and monitors
        "niri" => {
            let empty = json!({});
            niri::action(&text("action"), if args["args"].is_object() { args["args"].clone() } else { empty })
        }
        "focus_app" => app.focus_app(&text("app")).map(|found| json!(found)),
        "scratchpad.send" => done(app.send_to_scratchpad(args["id"].as_u64())),
        "scratchpad.toggle" => done(app.toggle_scratchpad()),
        "rules.pick" => {
            let answer = niri::request(&json!("PickWindow"))?;
            let window = &answer["PickedWindow"];
            if window.is_null() {
                return Err("No window was picked.".into());
            }
            Ok(json!({ "app": window["app_id"], "title": window["title"] }))
        }
        "rules.preview" => Ok(json!(kdl::rule(&args["rule"]))),
        "outputs.apply" => done(app.try_outputs(&args["monitors"].as_array().cloned().unwrap_or_default())),
        "outputs.confirm" => done(app.confirm_outputs()),
        "outputs.revert" => {
            app.revert_outputs();
            Ok(Value::Null)
        }
        "screenshot" => match text("what").as_str() {
            "screen" => niri::action("ScreenshotScreen", json!({ "write_to_disk": true, "show_pointer": false, "path": null })),
            "window" => niri::action("ScreenshotWindow", json!({ "id": null, "write_to_disk": true, "path": null })),
            _ => niri::action("Screenshot", json!({ "show_pointer": true, "path": null })),
        },

        // ---- Sound, brightness and power
        "volume" => done(volume(app, &text("what"), args["value"].as_f64())),
        "brightness" => {
            let current = app::brightness()["value"].as_f64();
            let current = current.ok_or("This computer has no screen brightness to change.")?;
            let new = match text("what").as_str() {
                "up" => current + 0.05,
                "down" => current - 0.05,
                _ => args["value"].as_f64().ok_or("Give a brightness from 0 to 1.")?,
            };
            let now = app::set_brightness(new)?;
            app.hub.publish("brightness", now);
            app.hub.event("shell", json!({ "action": "osd", "args": ["brightness"] }));
            Ok(Value::Null)
        }
        "caffeine" => {
            app.set_caffeine(flag("on"));
            Ok(app.hub.get("caffeine"))
        }
        "nightlight" => {
            let on = flag("on").unwrap_or(app.hub.get("nightlight") != true);
            done(app.change_setting("nightlight.on", &json!(on)))
        }
        "lock" => {
            app.lock_screen();
            Ok(Value::Null)
        }
        "locked" => {
            app.set_locked(flag("on").unwrap_or(true));
            Ok(Value::Null)
        }
        "power" => done(power(&text("what"))),
        "process.quit" => done(quit_process(args["pid"].as_u64().unwrap_or(0), flag("force").unwrap_or(false))),

        // ---- Opening things
        "terminal" => {
            let command: Vec<String> = args["command"].as_array().cloned().unwrap_or_default().iter().filter_map(|w| w.as_str().map(String::from)).collect();
            done(open_terminal(app, &command))
        }
        "open" => {
            let path = text("path");
            if util::start("xdg-open", &[&path]) { Ok(Value::Null) } else { Err("Opening files needs xdg-utils. Install it and try again.".into()) }
        }

        // ---- Looks and plugins
        "look.save" => done(app.save_look(&text("path"))),
        "look.read" => app.read_look(&text("path")),
        "look.apply" => done(app.apply_look(&text("path"))),
        "look.undo" => done(app.undo_look()),
        "plugins.list" => Ok(Value::Array(plugins(&app.settings.lock().unwrap().list("plugins.enabled")))),

        _ => Err(format!("There's no command called {cmd}.")),
    }
}

fn search_all(app: &App, text: &str) -> Vec<Value> {
    let text = text.trim();
    if text.is_empty() {
        return Vec::new();
    }
    let mut found: Vec<Value> = search::answer(text).into_iter().collect();
    let (look_for_files, folders) = {
        let settings = app.settings.lock().unwrap();
        // Settings can be found by name too.
        let mut hits: Vec<(i32, Value)> = settings
            .schema
            .iter()
            .filter(|item| item["hidden"] != true)
            .filter_map(|item| {
                let label = item["label"].as_str().unwrap_or("");
                let points = search::score(label, text).max(search::score(item["page"].as_str().unwrap_or(""), text) - 25);
                (points >= 30).then(|| (points, json!({ "kind": "setting", "key": item["key"], "name": label, "page": item["page"] })))
            })
            .collect();
        hits.sort_by_key(|(points, _)| -points);
        found.extend(hits.into_iter().take(3).map(|(_, item)| item));
        (settings.flag("launcher.files"), settings.list("launcher.file_folders"))
    };
    found.extend(search::ssh(text));
    found.extend(search::emoji(text, 3).into_iter().filter(|_| text.len() >= 3));
    if look_for_files {
        found.extend(search::files(&folders, text, 6));
    }
    found
}

fn change_clipboard(app: &App, change: impl FnOnce(&mut clipboard::Clipboard) -> Result<(), String>) -> Answer {
    change(&mut app.clipboard.lock().unwrap())?;
    app.publish_clipboard();
    Ok(Value::Null)
}

fn image_type(data: &[u8]) -> &'static str {
    image::guess_format(data).map(|format| format.to_mime_type()).unwrap_or("image/png")
}

fn copy_text(text: &str) -> Result<(), String> {
    copy(text.as_bytes(), None)
}

fn copy(data: &[u8], kind: Option<&str>) -> Result<(), String> {
    let mut command = Command::new("wl-copy");
    if let Some(kind) = kind {
        command.args(["--type", kind]);
    }
    let mut child = command.stdin(Stdio::piped()).stdout(Stdio::null()).stderr(Stdio::null()).spawn().map_err(|_| "Copying needs wl-clipboard. Install it and try again.")?;
    if let Some(mut input) = child.stdin.take() {
        use std::io::Write;
        input.write_all(data).map_err(|e| e.to_string())?;
    }
    std::thread::spawn(move || child.wait());
    Ok(())
}

fn volume(app: &App, what: &str, value: Option<f64>) -> Result<(), String> {
    let run = |args: &[&str]| util::output_of("wpctl", args).map(|_| ()).ok_or("Couldn't change the volume. Is PipeWire running?".to_string());
    let speaker = "@DEFAULT_AUDIO_SINK@";
    match what {
        "up" => {
            // Turning it up should also unmute it.
            run(&["set-mute", speaker, "0"])?;
            run(&["set-volume", "-l", "1.0", speaker, "5%+"])?;
        }
        "down" => run(&["set-volume", speaker, "5%-"])?,
        "mute" => run(&["set-mute", speaker, "toggle"])?,
        "mic-mute" => run(&["set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"])?,
        "set" => run(&["set-volume", "-l", "1.5", speaker, &format!("{:.2}", value.unwrap_or(0.5).clamp(0.0, 1.5))])?,
        _ => return Err("Volume can go up, down, mute, mic-mute or set.".into()),
    }
    let which = if what == "mic-mute" { "mic" } else { "volume" };
    app.hub.event("shell", json!({ "action": "osd", "args": [which] }));
    Ok(())
}

fn power(what: &str) -> Result<(), String> {
    // Use systemd's tool, or elogind's on systems without systemd.
    let tool = if util::has_program("systemctl") { "systemctl" } else { "loginctl" };
    let action = match what {
        "sleep" => "suspend",
        "hibernate" => "hibernate",
        "shutdown" => "poweroff",
        "restart" => "reboot",
        "logout" => return niri::action("Quit", json!({ "skip_confirmation": true })).map(|_| ()),
        _ => return Err("That isn't something I can do. Try sleep, shutdown, restart or logout.".into()),
    };
    let output = Command::new(tool).arg(action).stdin(Stdio::null()).output().map_err(|e| e.to_string())?;
    if output.status.success() { Ok(()) } else { Err(format!("The system said no: {}", String::from_utf8_lossy(&output.stderr).trim())) }
}

fn quit_process(pid: u64, force: bool) -> Result<(), String> {
    use std::os::unix::fs::MetadataExt;
    let owner = fs::metadata(format!("/proc/{pid}")).map_err(|_| "That program already closed.")?.uid();
    let me = fs::metadata("/proc/self").map(|info| info.uid()).unwrap_or(u32::MAX);
    if owner != me || pid < 2 {
        return Err("That program belongs to the system, so it can't be closed from here.".into());
    }
    let signal = if force { "-KILL" } else { "-TERM" };
    util::output_of("kill", &[signal, &pid.to_string()]).map(|_| ()).ok_or("Couldn't close it.".into())
}

fn open_terminal(app: &App, command: &[String]) -> Result<(), String> {
    let chosen = app.settings.lock().unwrap().text("launcher.terminal");
    let known = ["foot", "ghostty", "kitty", "alacritty", "wezterm", "kgx", "gnome-terminal", "konsole", "xfce4-terminal", "xterm"];
    let name = if !chosen.is_empty() {
        chosen
    } else {
        known.iter().find(|name| util::has_program(name)).ok_or("No terminal found. Install foot, kitty or Alacritty.")?.to_string()
    };
    let mut args: Vec<String> = Vec::new();
    if !command.is_empty() {
        // They all have a different way to say "run this".
        match name.as_str() {
            "foot" | "kitty" => {}
            "wezterm" => args.extend(["start".into(), "--".into()]),
            "kgx" | "gnome-terminal" => args.push("--".into()),
            _ => args.push("-e".into()),
        }
        args.extend(command.iter().cloned());
    }
    let args: Vec<&str> = args.iter().map(|a| a.as_str()).collect();
    if util::start(&name, &args) { Ok(()) } else { Err(format!("Couldn't start {name}. Is it installed?")) }
}

/// Reads plugin.toml from every plugin folder.
fn plugins(enabled: &[String]) -> Vec<Value> {
    let mut found = Vec::new();
    for folder in [waxwing_proto::config_dir().join("plugins"), waxwing_proto::share_dir().join("plugins")] {
        let mut folders: Vec<PathBuf> = fs::read_dir(folder).into_iter().flatten().flatten().map(|e| e.path()).collect();
        folders.sort();
        for folder in folders {
            let Ok(text) = fs::read_to_string(folder.join("plugin.toml")) else { continue };
            let Ok(info) = text.parse::<toml_edit::DocumentMut>() else { continue };
            let read = |name: &str| info.get(name).and_then(|v| v.as_str()).unwrap_or("").to_string();
            let uses: Vec<String> = info.get("uses").and_then(|v| v.as_array()).map(|a| a.iter().filter_map(|v| v.as_str().map(String::from)).collect()).unwrap_or_default();
            let id = folder.file_name().unwrap_or_default().to_string_lossy().to_string();
            // The main file has to be inside the plugin's own folder.
            let main = if read("main").is_empty() { "Main.qml".to_string() } else { read("main") };
            if main.contains("..") || main.starts_with('/') {
                continue;
            }
            found.push(json!({
                "id": id,
                "name": read("name"),
                "about": read("about"),
                "kind": read("kind"),
                "uses": uses,
                "on": enabled.contains(&id),
                "path": folder.to_string_lossy(),
                "main": folder.join(main).to_string_lossy(),
            }));
        }
    }
    found
}
