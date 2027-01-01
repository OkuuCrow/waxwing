//! The laptop battery: how full it is, how it did today, and how worn it is.

use crate::app::App;
use crate::util;
use serde_json::{json, Value};
use std::fs;
use std::path::PathBuf;

/// How long the graph goes back.
const KEEP_SECONDS: u64 = 24 * 3600;

fn folder() -> Option<PathBuf> {
    // Tests can point this at a pretend battery.
    let all = std::env::var("WAXWING_TEST_POWER").unwrap_or("/sys/class/power_supply".into());
    let mut folders = fs::read_dir(all).ok()?.flatten().map(|entry| entry.path());
    // A mouse can have a battery too. Those say "Device" here.
    folders.find(|f| util::read_trim(&f.join("type")).as_deref() == Some("Battery") && util::read_trim(&f.join("scope")).as_deref() != Some("Device"))
}

/// Percent, and if it's plugged in.
pub fn battery() -> Option<(u32, bool)> {
    let main = folder()?;
    let charge = util::read_number(&main.join("capacity"))? as u32;
    Some((charge, util::read_trim(&main.join("status")).as_deref() != Some("Discharging")))
}

fn file() -> PathBuf {
    waxwing_proto::state_dir().join("battery.json")
}

/// The graph: a list of [when, percent, plugged in].
fn history() -> Vec<(u64, u32, bool)> {
    serde_json::from_str(&fs::read_to_string(file()).unwrap_or_default()).unwrap_or_default()
}

/// Remembers how full it is. Runs every minute, but only writes every five,
/// or when it was plugged in or out.
pub fn remember(charge: u32, plugged: bool) {
    let now = util::now();
    let mut list = history();
    if list.last().is_some_and(|last| last.2 == plugged && now.saturating_sub(last.0) < 290) {
        return;
    }
    list.push((now, charge, plugged));
    list.retain(|one| now.saturating_sub(one.0) <= KEEP_SECONDS);
    util::write_atomic(&file(), json!(list).to_string().as_bytes()).ok();
}

/// Everything for the battery panel, or null on a computer without one.
pub fn info() -> Value {
    let Some(main) = folder() else { return Value::Null };
    let number = |name: &str| util::read_number(&main.join(name)).filter(|value| *value > 0.0);
    // Some laptops count energy and some count charge. The parts work the same.
    let new = number("energy_full_design").or(number("charge_full_design"));
    let full = number("energy_full").or(number("charge_full"));
    let health = new.zip(full).map(|(new, full)| (full / new * 100.0).round().min(100.0));
    let watts = number("power_now").map(|power| power / 1e6).or(number("current_now").zip(number("voltage_now")).map(|(amps, volts)| amps * volts / 1e12));
    json!({
        "history": history(),
        "health": health,
        "cycles": number("cycle_count"),
        "watts": watts.map(|watts| (watts * 10.0).round() / 10.0),
        "maker": util::read_trim(&main.join("manufacturer")),
        "limit": number("charge_control_end_threshold"),
    })
}

/// Says when it reached the level from the settings.
pub fn full_enough(app: &App, before: u32, now: u32, plugged: bool) {
    let line = app.settings.lock().unwrap().number("battery.tell_full") as u32;
    if line > 0 && plugged && before < line && now >= line {
        app.hub.event("battery_full", json!({ "percent": now }));
    }
}
