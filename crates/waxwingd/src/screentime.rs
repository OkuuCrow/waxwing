//! Counts how long you use each app. It's off unless you turn it on, and the
//! numbers never leave this computer.

use crate::util;
use chrono::{Local, NaiveDate};
use serde_json::{json, Value};
use std::collections::BTreeMap;
use std::fs;
use std::path::PathBuf;

/// Older days get deleted.
const KEEP_DAYS: i64 = 60;

fn folder() -> PathBuf {
    waxwing_proto::state_dir().join("screen-time")
}

fn read(day: NaiveDate) -> BTreeMap<String, u64> {
    let text = fs::read_to_string(folder().join(format!("{day}.json"))).unwrap_or_default();
    serde_json::from_str(&text).unwrap_or_default()
}

#[derive(Default)]
pub struct Counter {
    /// Seconds that aren't in the file yet.
    waiting: BTreeMap<String, u64>,
}

impl Counter {
    /// Call this every second with the app you're using.
    pub fn tick(&mut self, app: &str) {
        if !app.is_empty() {
            *self.waiting.entry(app.to_string()).or_default() += 1;
        }
    }

    /// Call this every minute. Writing every second would wear out the disk.
    pub fn save(&mut self) {
        if self.waiting.is_empty() {
            return;
        }
        let today = Local::now().date_naive();
        let mut day = read(today);
        for (app, seconds) in std::mem::take(&mut self.waiting) {
            *day.entry(app).or_default() += seconds;
        }
        util::write_atomic(&folder().join(format!("{today}.json")), json!(day).to_string().as_bytes()).ok();
        tidy(today);
    }
}

fn tidy(today: NaiveDate) {
    for entry in fs::read_dir(folder()).into_iter().flatten().flatten() {
        let name = entry.path().file_stem().unwrap_or_default().to_string_lossy().to_string();
        let old = NaiveDate::parse_from_str(&name, "%Y-%m-%d").is_ok_and(|day| (today - day).num_days() > KEEP_DAYS);
        if old {
            fs::remove_file(entry.path()).ok();
        }
    }
}

pub fn forget() {
    fs::remove_dir_all(folder()).ok();
}

/// The last seven days, oldest first: [{day, total, apps: [{app, seconds}]}].
pub fn week() -> Value {
    let today = Local::now().date_naive();
    let days = (0..7).rev().map(|ago| {
        let day = today - chrono::Duration::days(ago);
        let mut apps: Vec<(String, u64)> = read(day).into_iter().collect();
        apps.sort_by_key(|(_, seconds)| std::cmp::Reverse(*seconds));
        let total: u64 = apps.iter().map(|(_, seconds)| seconds).sum();
        let apps: Vec<Value> = apps.into_iter().take(12).map(|(app, seconds)| json!({ "app": app, "seconds": seconds })).collect();
        json!({ "day": day.to_string(), "total": total, "apps": apps })
    });
    Value::Array(days.collect())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn counts_seconds() {
        let mut counter = Counter::default();
        for _ in 0..3 {
            counter.tick("foot");
        }
        counter.tick("");
        counter.tick("firefox");
        assert_eq!(counter.waiting["foot"], 3);
        assert_eq!(counter.waiting.len(), 2);
    }
}
