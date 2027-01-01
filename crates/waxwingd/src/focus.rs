//! Focus candles. You burn one, rest, and burn the next one. It also counts
//! how many you burnt each day.

use crate::app::App;
use crate::util;
use chrono::{Duration, Local, NaiveDate};
use serde_json::{json, Value};
use std::collections::BTreeMap;
use std::fs;
use std::path::PathBuf;

/// Older days get deleted.
const KEEP_DAYS: i64 = 366;

fn file() -> PathBuf {
    waxwing_proto::state_dir().join("candles.json")
}

fn read() -> BTreeMap<String, u32> {
    serde_json::from_str(&fs::read_to_string(file()).unwrap_or_default()).unwrap_or_default()
}

/// Adds one candle to today.
fn count_one(app: &App) {
    let today = Local::now().date_naive();
    let mut days = read();
    *days.entry(today.to_string()).or_default() += 1;
    days.retain(|day, _| NaiveDate::parse_from_str(day, "%Y-%m-%d").is_ok_and(|day| (today - day).num_days() < KEEP_DAYS));
    util::write_atomic(&file(), json!(days).to_string().as_bytes()).ok();
    publish(app);
}

/// How many days in a row, up to today. Today only counts once you start.
fn streak(days: &BTreeMap<String, u32>, today: NaiveDate) -> u32 {
    let burnt = |day: NaiveDate| days.get(&day.to_string()).copied().unwrap_or(0) > 0;
    let mut day = if burnt(today) { today } else { today - Duration::days(1) };
    let mut count = 0;
    while burnt(day) {
        count += 1;
        day -= Duration::days(1);
    }
    count
}

pub fn publish(app: &App) {
    let days = read();
    let today = Local::now().date_naive();
    let week: Vec<Value> = (0..7)
        .rev()
        .map(|ago| {
            let day = (today - Duration::days(ago)).to_string();
            json!({ "day": day, "count": days.get(&day).copied().unwrap_or(0) })
        })
        .collect();
    let total: u32 = days.values().sum();
    app.hub.publish("candles", json!({ "today": days.get(&today.to_string()).copied().unwrap_or(0), "week": week, "streak": streak(&days, today), "total": total }));
}

/// What comes after this one: (kind, round, seconds).
fn next(kind: &str, round: u64, rounds: u64, focus: u64, rest: u64, long_rest: u64) -> (&'static str, u64, u64) {
    if kind == "focus" {
        ("rest", round, if round >= rounds { long_rest } else { rest })
    } else if round >= rounds {
        ("focus", 1, focus)
    } else {
        ("focus", round + 1, focus)
    }
}

pub fn start(app: &App, kind: &str, round: u64, seconds: u64) {
    let rounds = app.settings.lock().unwrap().number("focus.rounds") as u64;
    app.start_timer(json!({ "kind": kind, "length": seconds, "ends": util::now() + seconds, "label": "", "round": round, "rounds": rounds }));
}

/// A timer ran out. Counts the candle and starts the next part.
pub fn finished(app: &App, timer: &Value) {
    let kind = timer["kind"].as_str().unwrap_or("");
    if kind == "focus" {
        count_one(app);
    }
    if kind == "timer" || kind.is_empty() {
        return;
    }
    if app.settings.lock().unwrap().flag("focus.auto") {
        go_on(app, timer);
    }
}

/// Starts whatever comes next.
pub fn go_on(app: &App, timer: &Value) {
    let (rounds, focus, rest, long_rest) = {
        let settings = app.settings.lock().unwrap();
        let minutes = |key: &str| (settings.number(key) * 60.0) as u64;
        (settings.number("focus.rounds") as u64, minutes("calendar.focus_minutes"), minutes("focus.rest_minutes"), minutes("focus.long_rest_minutes"))
    };
    let (kind, round, seconds) = next(timer["kind"].as_str().unwrap_or(""), timer["round"].as_u64().unwrap_or(1), rounds, focus, rest, long_rest);
    start(app, kind, round, seconds);
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn rounds_go_around() {
        assert_eq!(next("focus", 1, 4, 1500, 300, 900), ("rest", 1, 300));
        assert_eq!(next("rest", 1, 4, 1500, 300, 900), ("focus", 2, 1500));
        assert_eq!(next("focus", 4, 4, 1500, 300, 900), ("rest", 4, 900));
        assert_eq!(next("rest", 4, 4, 1500, 300, 900), ("focus", 1, 1500));
    }

    #[test]
    fn days_in_a_row() {
        let day = |text: &str| NaiveDate::parse_from_str(text, "%Y-%m-%d").unwrap();
        let days: BTreeMap<String, u32> = [("2026-12-28", 1), ("2026-12-29", 3), ("2026-12-30", 2)].iter().map(|(d, n)| (d.to_string(), *n)).collect();
        assert_eq!(streak(&days, day("2026-12-31")), 3);
        assert_eq!(streak(&days, day("2027-01-01")), 0);
    }
}
