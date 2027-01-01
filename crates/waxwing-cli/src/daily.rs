//! The to-do list, the forecast, focus candles, backups, cursors, icons and the bird.

use crate::talk::{ask, items, say, say_json, tell, text, topic, Done};
use serde_json::{json, Value};
use std::path::Path;

/// "Essay (Fri 1 Jan, 17:00)"
fn describe(item: &Value) -> String {
    let mut when = text(item, "due").to_string();
    if let Ok(day) = chrono::NaiveDate::parse_from_str(&when, "%Y-%m-%d") {
        when = day.format("%a %-d %b").to_string();
    }
    if !text(item, "at").is_empty() {
        when += &format!(", {}", text(item, "at"));
    }
    let star = if item["important"] == true { "! " } else { "" };
    if when.is_empty() { format!("{star}{}", text(item, "text")) } else { format!("{star}{} ({when})", text(item, "text")) }
}

pub fn todo_list(as_json: bool) -> Done {
    let list = topic("todo")?;
    if as_json {
        say_json(&list);
        return Ok(());
    }
    for (number, item) in items(&list).iter().enumerate() {
        let mark = if item["done"] == true { "x" } else { " " };
        say(format!("{:>3} [{mark}] {}", number + 1, describe(item)));
    }
    if items(&list).is_empty() {
        say("Nothing to do. Add something with: waxwing todo add buy milk tomorrow");
    }
    Ok(())
}

pub fn todo_add(words: &[String]) -> Done {
    let item = ask("todo.add", json!({ "text": words.join(" ") }))?;
    say(format!("Added: {}", describe(&item)));
    Ok(())
}

/// Does something to one line. The number is the one from the list.
pub fn todo_change(cmd: &str, number: usize) -> Done {
    let list = topic("todo")?;
    let item = number.checked_sub(1).and_then(|place| items(&list).get(place)).ok_or("There's no line with that number. See them with: waxwing todo list")?;
    tell(cmd, json!({ "place": item["place"], "text": item["text"], "done": item["done"] != true }))
}

pub fn weather(as_json: bool) -> Done {
    let forecast = topic("weather")?;
    if as_json {
        say_json(&forecast);
        return Ok(());
    }
    if forecast.is_null() {
        return Err("The forecast is off. Pick a place with: waxwing weather set Lisbon".into());
    }
    if !text(&forecast, "problem").is_empty() {
        say(text(&forecast, "problem"));
    }
    let now = &forecast["now"];
    if now.is_null() {
        return Ok(());
    }
    // This tool always prints Celsius. Scripts can do their own sums.
    let round = |value: &Value| value.as_f64().unwrap_or(0.0).round();
    say(format!("{}: {}°C, feels like {}°C, {}", text(&forecast, "place"), round(&now["temperature"]), round(&now["feels"]), sky(now["code"].as_u64().unwrap_or(0))));
    for day in items(&forecast["days"]) {
        let name = chrono::NaiveDate::parse_from_str(text(day, "time"), "%Y-%m-%d").map(|day| day.format("%a %-d %b").to_string()).unwrap_or_default();
        say(format!("  {name:<11} {:>3} to {:>3}°C  {}", round(&day["low"]), round(&day["high"]), sky(day["code"].as_u64().unwrap_or(0))));
    }
    say("Weather data by Open-Meteo.com");
    Ok(())
}

/// The numbers are from the World Meteorological Organization.
fn sky(code: u64) -> &'static str {
    match code {
        0 | 1 => "clear",
        2 => "some clouds",
        3 => "cloudy",
        45 | 48 => "fog",
        51..=57 => "drizzle",
        71..=77 | 85 | 86 => "snow",
        61..=67 | 80..=82 => "rain",
        _ => "thunder",
    }
}

/// Uses the first place with this name, and says which one that is.
pub fn weather_set(words: &[String]) -> Done {
    let found = ask("weather.find", json!({ "name": words.join(" ") }))?;
    let place = items(&found).first().ok_or("There's no place with that name.")?;
    tell("weather.set", place.clone())?;
    say(format!("The forecast is for {}, {} now.", text(place, "name"), text(place, "detail")));
    Ok(())
}

pub fn focus_stats(as_json: bool) -> Done {
    let candles = topic("candles")?;
    if as_json {
        say_json(&candles);
        return Ok(());
    }
    for day in items(&candles["week"]) {
        say(format!("{}  {}", text(day, "day"), "|".repeat(day["count"].as_u64().unwrap_or(0) as usize)));
    }
    say(format!("{} today, {} days in a row, {} in all.", candles["today"], candles["streak"], candles["total"]));
    Ok(())
}

/// Cursors and icons come from the same store and work the same way.
pub struct Kind {
    command: &'static str,
    /// How waxwingd's commands start
    group: &'static str,
    pub setting: &'static str,
}
pub const CURSORS: Kind = Kind { command: "cursor", group: "cursors", setting: "look.cursor_theme" };
pub const ICONS: Kind = Kind { command: "icons", group: "icons", setting: "look.icon_theme" };

impl Kind {
    pub fn ask(&self, what: &str, args: Value) -> Result<Value, String> {
        ask(&format!("{}.{what}", self.group), args)
    }

    pub fn list(&self, as_json: bool) -> Done {
        let list = self.ask("list", json!({}))?;
        if as_json {
            say_json(&list);
            return Ok(());
        }
        let used = ask("get", json!({ "key": self.setting }))?;
        for one in items(&list) {
            let mark = if one["id"] == used { "*" } else { " " };
            say(format!("{mark} {}", text(one, "id")));
        }
        Ok(())
    }

    pub fn find(&self, words: &str, as_json: bool) -> Done {
        let found = self.ask("search", json!({ "text": words, "sort": "popular", "page": 0 }))?;
        if as_json {
            say_json(&found);
            return Ok(());
        }
        for one in items(&found) {
            say(format!("{:>9}  {} by {}, {} downloads", one["id"].to_string(), text(one, "name"), text(one, "by"), one["downloads"]));
        }
        say(if items(&found).is_empty() { "Nothing with that name.".to_string() } else { format!("Get one with: waxwing {} get NUMBER", self.command) });
        Ok(())
    }

    /// Without a file number it lists the files, if there's more than one.
    pub fn get(&self, which: &str, file: Option<u64>) -> Done {
        let found = self.ask("search", json!({ "text": which, "sort": "popular", "page": 0 }))?;
        let is_number = which.contains("/p/") || which.parse::<u64>().is_ok();
        let one = items(&found).first().filter(|_| is_number).ok_or(format!("That's not a number from: waxwing {} find", self.command))?;
        let files = items(&one["files"]);
        if file.is_none() && files.len() > 1 {
            say(format!("This one has a few files. Say which one, like: waxwing {} get NUMBER FILE", self.command));
            for file in files {
                say(format!("{:>3}  {}", file["number"].to_string(), text(file, "name")));
            }
            return Ok(());
        }
        say(format!("Downloading {}...", text(one, "name")));
        used(&self.ask("install", json!({ "id": one["id"], "file": file }))?);
        Ok(())
    }

    pub fn import(&self, file: &Path) -> Done {
        let path = std::path::absolute(file).map_err(|e| e.to_string())?;
        used(&self.ask("import", json!({ "path": path.to_string_lossy() }))?);
        Ok(())
    }
}

fn used(answer: &Value) {
    let names: Vec<&str> = items(&answer["names"]).iter().filter_map(|name| name.as_str()).collect();
    say(format!("Installed {}. You're using {} now.", names.join(", "), names.first().unwrap_or(&"it")));
}

pub fn backup(cmd: &str, file: &Path) -> Done {
    // waxwingd runs in another folder, so give it the whole path.
    let path = std::path::absolute(file).map_err(|e| e.to_string())?;
    let answer = ask(cmd, json!({ "path": path.to_string_lossy() }))?;
    if cmd == "backup.save" {
        say(format!("Saved {answer} files in {}", path.display()));
    } else {
        say(format!("Put back {} files. What you had before is in {}", answer["files"], text(&answer, "before")));
    }
    Ok(())
}
