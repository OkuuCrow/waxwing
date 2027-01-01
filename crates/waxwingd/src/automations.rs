//! "When this happens, do that." Each automation is a table like this:
//!
//! { name = "Work", when = "wifi", wifi = "Office", do = "setting",
//!   setting = "sounds.on", value = "false" }
//!
//! "when" is something that's true or not true right now. Once it becomes
//! true we do the thing, and we put it back when it stops, unless "keep" is on.
//! "paused" switches one off.

use crate::app::App;
use crate::{gamemode, util};
use chrono::{Datelike, Local, Timelike};
use serde_json::{json, Map, Value};
use std::fs;
use std::path::PathBuf;

/// What's going on right now. The tests make their own.
#[derive(Default)]
pub struct Facts {
    pub minute: u32,
    /// "mon", "tue" and so on
    pub day: String,
    pub yesterday: String,
    pub apps: Vec<String>,
    pub monitors: Vec<String>,
    pub wifi: String,
    /// Percent and if it's plugged in. None without a battery.
    pub battery: Option<(u32, bool)>,
    pub dark: bool,
    pub focusing: bool,
    pub locked: bool,
}

const DAYS: [&str; 7] = ["mon", "tue", "wed", "thu", "fri", "sat", "sun"];

/// "22:30" as minutes since midnight.
fn minutes(time: &str) -> Option<u32> {
    let (hour, minute) = time.trim().split_once(':')?;
    let (hour, minute) = (hour.parse::<u32>().ok()?, minute.parse::<u32>().ok()?);
    (hour < 24 && minute < 60).then_some(hour * 60 + minute)
}

fn right_day(days: &str, day: &str) -> bool {
    match days {
        "" | "every" => true,
        "weekdays" => !["sat", "sun"].contains(&day),
        "weekend" => ["sat", "sun"].contains(&day),
        list => list.split(',').any(|one| one.trim().to_lowercase().starts_with(day)),
    }
}

/// Is this automation's "when" true?
pub fn is_true(automation: &Value, facts: &Facts) -> bool {
    let text = |name: &str| automation[name].as_str().unwrap_or("").trim().to_string();
    match text("when").as_str() {
        "time" => {
            let Some(from) = minutes(&text("from")) else { return false };
            // Without an end it's only for that one minute.
            let to = minutes(&text("to")).unwrap_or((from + 1) % 1440);
            let days = text("days");
            if from <= to {
                (from..to).contains(&facts.minute) && right_day(&days, &facts.day)
            } else if facts.minute >= from {
                right_day(&days, &facts.day)
            } else {
                // Past midnight. It started yesterday, so that's the day that counts.
                facts.minute < to && right_day(&days, &facts.yesterday)
            }
        }
        "app" => {
            let app = text("app").to_lowercase();
            !app.is_empty() && facts.apps.iter().any(|open| crate::app::same_app(open, app.trim_end_matches(".desktop")))
        }
        "monitor" => match text("monitor").as_str() {
            "" => facts.monitors.len() > 1,
            name => facts.monitors.iter().any(|monitor| monitor == name),
        },
        "wifi" => !text("wifi").is_empty() && facts.wifi == text("wifi"),
        "unplugged" => facts.battery.is_some_and(|(_, plugged)| !plugged),
        "low" => facts.battery.is_some_and(|(charge, plugged)| !plugged && charge as f64 <= automation["percent"].as_f64().unwrap_or(20.0)),
        "dark" => facts.dark,
        "focus" => facts.focusing,
        "locked" => facts.locked,
        _ => false,
    }
}

/// The settings an automation changes. The simple choices are settings too.
fn changes(automation: &Value) -> Vec<(String, Value)> {
    let one = |key: &str, value: Value| vec![(key.to_string(), value)];
    match automation["do"].as_str().unwrap_or("") {
        "quiet" => one("notifications.dnd", json!(true)),
        "dark" => one("colour.mode", json!("dark")),
        "light" => one("colour.mode", json!("light")),
        "nightlight" => one("nightlight.on", json!(true)),
        "wallpaper" => one("wallpaper.path", automation["file"].clone()),
        "setting" => {
            let key = automation["setting"].as_str().unwrap_or("").trim();
            let written = automation["value"].as_str().unwrap_or("").trim();
            // "true" and "40" aren't words. Everything else is.
            let value = match written {
                "on" => json!(true),
                "off" => json!(false),
                _ => serde_json::from_str(written).unwrap_or(json!(written)),
            };
            one(key, value)
        }
        _ => Vec::new(),
    }
}

/// Which ones are on now, and what was there before. It's a file, so a
/// restart in the middle can't lose your old settings.
fn file() -> PathBuf {
    waxwing_proto::state_dir().join("automations.json")
}

fn wifi_name() -> String {
    let list = util::output_of("nmcli", &["-t", "-f", "ACTIVE,SSID", "device", "wifi", "list", "--rescan", "no"]).unwrap_or_default();
    list.lines().find_map(|line| line.strip_prefix("yes:")).unwrap_or("").replace("\\:", ":")
}

fn look_around(app: &App, need_wifi: bool) -> Facts {
    let now = Local::now();
    let day = |number: u32| DAYS[number as usize % 7].to_string();
    let today = now.weekday().num_days_from_monday();
    let apps = app.world.lock().unwrap().windows.iter().filter_map(|w| w["app_id"].as_str().map(String::from)).collect();
    Facts {
        minute: now.hour() * 60 + now.minute(),
        day: day(today),
        yesterday: day(today + 6),
        apps,
        monitors: app.hub.get("outputs").as_object().map(|map| map.keys().cloned().collect()).unwrap_or_default(),
        wifi: if need_wifi { wifi_name() } else { String::new() },
        battery: crate::power::battery(),
        dark: app.is_dark(),
        focusing: app.hub.get("timer")["kind"] == "focus",
        locked: app.is_locked(),
    }
}

/// Runs every few seconds. Starts and ends whatever has to.
pub fn check(app: &App) {
    let all = app.settings.lock().unwrap().get("automations");
    let all = all.as_array().cloned().unwrap_or_default();
    let mut running: Map<String, Value> = serde_json::from_str(&fs::read_to_string(file()).unwrap_or_default()).unwrap_or_default();
    if all.is_empty() && running.is_empty() {
        return;
    }
    let facts = look_around(app, all.iter().any(|one| one["when"] == "wifi" && one["paused"] != true));

    // The whole table is the name, so changing one ends the old version of it.
    let wanted: Vec<(String, &Value)> = all.iter().filter(|one| one["paused"] != true && is_true(one, &facts)).map(|one| (one.to_string(), one)).collect();
    let ended: Vec<String> = running.keys().filter(|name| !wanted.iter().any(|(other, _)| other == *name)).cloned().collect();
    let started: Vec<&(String, &Value)> = wanted.iter().filter(|(name, _)| !running.contains_key(name)).collect();
    if ended.is_empty() && started.is_empty() {
        return;
    }

    for name in &ended {
        let old = running.remove(name).unwrap_or_default();
        finish(app, &old);
    }
    for (name, automation) in &started {
        let undo = begin(app, automation);
        running.insert(name.clone(), undo);
    }
    if running.is_empty() {
        fs::remove_file(file()).ok();
    } else {
        util::write_atomic(&file(), Value::Object(running.clone()).to_string().as_bytes()).ok();
    }
    publish(app, &running);
}

/// Tells Settings which ones are on right now.
fn publish(app: &App, running: &Map<String, Value>) {
    let names: Vec<&str> = running.values().filter_map(|one| one["name"].as_str()).collect();
    app.hub.publish("automations", json!(names));
}

/// Does the thing. Answers with what's needed to put it back.
fn begin(app: &App, automation: &Value) -> Value {
    let text = |name: &str| automation[name].as_str().unwrap_or("").to_string();
    let mut settings = Map::new();
    let mut problem = None;
    for (key, value) in changes(automation) {
        let old = app.settings.lock().unwrap().get(&key);
        if old == value {
            continue;
        }
        match app.change_setting(&key, &value) {
            Ok(()) => {
                settings.insert(key.clone(), json!({ "old": old, "new": app.settings.lock().unwrap().get(&key) }));
            }
            Err(why) => problem = Some(why),
        }
    }
    let mut look = false;
    let mut game = false;
    let result = match automation["do"].as_str().unwrap_or("") {
        "look" => app.use_ready_look(&text("look")).map(|_| look = true),
        "game" if !gamemode::is_on() => gamemode::set(app, true).map(|_| game = true),
        "run" => {
            util::start("sh", &["-c", &text("run")]);
            Ok(())
        }
        "open" => {
            app.hub.event("shell", json!({ "action": "open-app", "args": [text("open")] }));
            Ok(())
        }
        "say" => {
            app.hub.event("say", json!({ "text": text("say") }));
            Ok(())
        }
        _ => Ok(()),
    };
    if let Some(why) = problem.or(result.err()) {
        app.hub.event("error", json!({ "text": format!("The automation \"{}\" didn't work. {why}", text("name")) }));
    }
    let undo = automation["keep"] != true;
    json!({ "name": automation["name"], "settings": if undo { settings } else { Map::new() }, "look": look && undo, "game": game && undo })
}

fn finish(app: &App, before: &Value) {
    for (key, change) in before["settings"].as_object().cloned().unwrap_or_default() {
        // If you changed it yourself in the meantime, leave it like that.
        let now = app.settings.lock().unwrap().get(&key);
        if now == change["new"] {
            app.put_back(&key, &change["old"]);
        }
    }
    if before["look"] == true {
        app.undo_look().ok();
    }
    if before["game"] == true {
        gamemode::set(app, false).ok();
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn at(day: &str, yesterday: &str, hour: u32, minute: u32) -> Facts {
        Facts { minute: hour * 60 + minute, day: day.into(), yesterday: yesterday.into(), ..Facts::default() }
    }

    #[test]
    fn times_and_days() {
        let work = json!({ "when": "time", "from": "09:00", "to": "17:00", "days": "weekdays" });
        assert!(is_true(&work, &at("thu", "wed", 9, 0)) && is_true(&work, &at("thu", "wed", 16, 59)));
        assert!(!is_true(&work, &at("thu", "wed", 17, 0)) && !is_true(&work, &at("sat", "fri", 12, 0)));
        // Friday night goes on into Saturday morning.
        let night = json!({ "when": "time", "from": "22:00", "to": "02:00", "days": "fri" });
        assert!(is_true(&night, &at("fri", "thu", 23, 0)) && is_true(&night, &at("sat", "fri", 1, 0)));
        assert!(!is_true(&night, &at("fri", "thu", 1, 0)));
        assert!(!is_true(&json!({ "when": "time", "from": "soon" }), &at("fri", "thu", 1, 0)));
    }

    #[test]
    fn other_reasons() {
        let facts = Facts { apps: vec!["org.mozilla.firefox".into()], monitors: vec!["eDP-1".into(), "DP-1".into()], wifi: "Office".into(), battery: Some((18, false)), ..Facts::default() };
        assert!(is_true(&json!({ "when": "app", "app": "firefox" }), &facts));
        assert!(!is_true(&json!({ "when": "app", "app": "" }), &facts));
        assert!(is_true(&json!({ "when": "monitor", "monitor": "" }), &facts) && !is_true(&json!({ "when": "monitor", "monitor": "DP-2" }), &facts));
        assert!(is_true(&json!({ "when": "wifi", "wifi": "Office" }), &facts) && !is_true(&json!({ "when": "wifi", "wifi": "" }), &Facts::default()));
        assert!(is_true(&json!({ "when": "low", "percent": 20 }), &facts) && !is_true(&json!({ "when": "low", "percent": 10 }), &facts));
        assert!(is_true(&json!({ "when": "unplugged" }), &facts) && !is_true(&json!({ "when": "unplugged" }), &Facts::default()));
        assert!(!is_true(&json!({}), &facts));
    }

    #[test]
    fn written_values() {
        let value = |text: &str| changes(&json!({ "do": "setting", "setting": "a.b", "value": text }))[0].1.clone();
        assert_eq!(value("off"), json!(false));
        assert_eq!(value("40"), json!(40));
        assert_eq!(value("islands"), json!("islands"));
        assert!(changes(&json!({ "do": "say" })).is_empty());
    }
}
