//! Game mode turns off things that get in the way, and puts every one of
//! them back when it's switched off.

use crate::app::App;
use crate::{niri, util};
use serde_json::{json, Value};
use std::fs;
use std::path::PathBuf;

/// What it was like before. It's a file, so a crash can't lose it.
fn file() -> PathBuf {
    waxwing_proto::state_dir().join("before-game-mode.json")
}

pub fn is_on() -> bool {
    file().exists()
}

fn screens_that_can_sync(app: &App) -> Vec<String> {
    let outputs = app.hub.get("outputs");
    let list = outputs.as_object().cloned().unwrap_or_default();
    // Leave a monitor alone if you already have this on.
    list.into_iter().filter(|(_, o)| o["vrr_supported"] == true && o["vrr_enabled"] != true).map(|(name, _)| name).collect()
}

fn set_sync(name: &str, on: bool) {
    let change = json!({ "Vrr": { "vrr": { "vrr": on, "on_demand": false } } });
    niri::request(&json!({ "Output": { "output": name, "action": change } })).ok();
}

/// Switches it. Answers with a list of what changed, to show you.
pub fn set(app: &App, on: bool) -> Result<Vec<String>, String> {
    let changes = if on { start(app)? } else { stop(app)? };
    app.hub.publish("game_mode", json!(on));
    Ok(changes)
}

fn start(app: &App) -> Result<Vec<String>, String> {
    if is_on() {
        return Ok(Vec::new());
    }
    let mut changes = Vec::new();
    let mut settings = json!({});
    for (key, value, words) in [
        ("look.motion", json!("off"), "Animations are off"),
        ("look.blur", json!(false), "Blur is off"),
        ("notifications.dnd", json!(true), "Notifications are quiet"),
    ] {
        let old = app.settings.lock().unwrap().get(key);
        if old != value {
            settings[key] = old;
            changes.push((key, value, words));
        }
    }
    let screens = screens_that_can_sync(app);
    let profile = util::output_of("powerprofilesctl", &["get"]).map(|text| text.trim().to_string());
    let awake = app.hub.get("caffeine") == true;
    // Write down the old values first, and only then change anything.
    let before = json!({ "settings": settings, "screens": screens, "profile": profile, "awake": awake });
    util::write_atomic(&file(), before.to_string().as_bytes())?;

    let mut words = Vec::new();
    for (key, value, text) in changes {
        app.change_setting(key, &value)?;
        words.push(text.to_string());
    }
    for screen in &screens {
        set_sync(screen, true);
        words.push(format!("Variable refresh is on for {screen}"));
    }
    if profile.is_some_and(|p| p != "performance") && util::output_of("powerprofilesctl", &["set", "performance"]).is_some() {
        words.push("The computer runs at full speed".into());
    }
    if !awake {
        app.set_caffeine(Some(true));
        words.push("The screen stays on".into());
    }
    Ok(words)
}

fn stop(app: &App) -> Result<Vec<String>, String> {
    let Ok(text) = fs::read_to_string(file()) else { return Ok(Vec::new()) };
    fs::remove_file(file()).ok();
    let before: Value = serde_json::from_str(&text).unwrap_or_default();
    for (key, value) in before["settings"].as_object().cloned().unwrap_or_default() {
        app.change_setting(&key, &value)?;
    }
    for screen in before["screens"].as_array().cloned().unwrap_or_default() {
        set_sync(screen.as_str().unwrap_or(""), false);
    }
    if let Some(profile) = before["profile"].as_str() {
        util::output_of("powerprofilesctl", &["set", profile]);
    }
    if before["awake"] != true {
        app.set_caffeine(Some(false));
    }
    Ok(vec!["Everything is back to how it was".into()])
}
