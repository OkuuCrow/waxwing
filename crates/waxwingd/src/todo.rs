//! The to-do list. It's a plain todo.txt file, so other apps and phones can
//! use it too. The format is described at http://todotxt.org.
//!
//! One line is one thing: "(A) 2026-12-31 Buy milk due:2027-01-02 at:14:00".
//! Lines that start with "x " are done.

use crate::app::App;
use crate::{calendar, util};
use chrono::{Local, NaiveDate, NaiveDateTime, NaiveTime};
use serde_json::{json, Value};
use std::fs;
use std::path::PathBuf;

#[derive(Clone, Debug, PartialEq)]
pub struct Item {
    pub text: String,
    pub done: Option<NaiveDate>,
    pub made: Option<NaiveDate>,
    pub due: Option<NaiveDate>,
    pub at: Option<NaiveTime>,
    pub important: bool,
    /// Words like "rec:1w" that we don't use. They get written back.
    other: Vec<String>,
}

fn date(word: &str) -> Option<NaiveDate> {
    NaiveDate::parse_from_str(word, "%Y-%m-%d").ok()
}

impl Item {
    /// Reads one line of the file.
    pub fn read(line: &str) -> Option<Item> {
        let mut words: Vec<&str> = line.split_whitespace().collect();
        if words.is_empty() {
            return None;
        }
        let mut item = Item { text: String::new(), done: None, made: None, due: None, at: None, important: false, other: Vec::new() };
        let finished = words[0] == "x" && words.len() > 1;
        if finished {
            words.remove(0);
        }
        let letter = words[0].as_bytes();
        if letter.len() == 3 && letter[0] == b'(' && letter[2] == b')' && letter[1].is_ascii_uppercase() {
            // Only A means important here. Keep the others as they are.
            if letter[1] == b'A' { item.important = true } else { item.other.push(words[0].to_string()) }
            words.remove(0);
        }
        // Done lines have the finished date first, and then the day it was made.
        if let Some(first) = words.first().and_then(|word| date(word)) {
            words.remove(0);
            if finished { item.done = Some(first) } else { item.made = Some(first) }
        }
        if finished {
            if let Some(second) = words.first().and_then(|word| date(word)) {
                words.remove(0);
                item.made = Some(second);
            }
            item.done = item.done.or(Some(Local::now().date_naive()));
        }
        let mut text = Vec::new();
        for word in words {
            if let Some(day) = word.strip_prefix("due:").and_then(date) {
                item.due = Some(day);
            } else if let Some(time) = word.strip_prefix("at:").and_then(|time| NaiveTime::parse_from_str(time, "%H:%M").ok()) {
                item.at = Some(time);
            } else if word == "pri:A" {
                item.important = true;
            } else if is_extra(word) {
                item.other.push(word.to_string());
            } else {
                text.push(word);
            }
        }
        item.text = text.join(" ");
        if item.text.is_empty() { None } else { Some(item) }
    }

    pub fn write(&self) -> String {
        let mut words = Vec::new();
        let letter = self.other.iter().find(|word| word.starts_with('('));
        match self.done {
            Some(day) => words.extend(["x".to_string(), day.to_string()]),
            None if self.important => words.push("(A)".into()),
            None => words.extend(letter.cloned()),
        }
        words.extend(self.made.map(|day| day.to_string()));
        words.push(self.text.clone());
        words.extend(self.due.map(|day| format!("due:{day}")));
        words.extend(self.at.map(|time| format!("at:{}", time.format("%H:%M"))));
        if self.done.is_some() && self.important {
            words.push("pri:A".into()); // a done line has no place for (A)
        }
        words.extend(self.other.iter().filter(|word| !word.starts_with('(')).cloned());
        words.join(" ")
    }

    /// When it has to be finished. Without a time that's the end of the day.
    fn deadline(&self) -> Option<NaiveDateTime> {
        self.due.map(|day| day.and_time(self.at.unwrap_or(NaiveTime::from_hms_opt(23, 59, 0).unwrap_or_default())))
    }
}

/// "rec:1w" and "t:2027-01-01" are for other apps. "http://..." is just text.
fn is_extra(word: &str) -> bool {
    word.split_once(':').is_some_and(|(name, value)| ["rec", "t", "pri", "id"].contains(&name) && !value.is_empty())
}

/// Works out what somebody typed, like "buy milk tomorrow 5pm !".
pub fn understand(text: &str, now: NaiveDateTime) -> Result<Item, String> {
    let mut words: Vec<&str> = text.split_whitespace().collect();
    let important = words.first().is_some_and(|word| *word == "!") || words.last().is_some_and(|word| word.ends_with('!') && word.trim_end_matches('!').is_empty());
    words.retain(|word| !word.trim_matches('!').is_empty());
    // Words like "by" sound right in front of a day, but don't belong in the text.
    let plain = words.join(" ");
    if plain.is_empty() {
        return Err("Write what you have to do, like \"buy milk tomorrow\".".into());
    }
    let mut item = Item { text: plain.clone(), done: None, made: Some(now.date()), due: None, at: None, important, other: Vec::new() };
    let lower = plain.to_lowercase();
    // The calendar already knows how to read days and times.
    if let Ok(event) = calendar::understand(&plain, now, None) {
        let found_day = event.all_day && event.start.date() != now.date();
        let says_today = lower.split(' ').any(|word| ["today", "tonight"].contains(&word));
        if found_day || says_today || !event.all_day {
            let title = event.title.trim_end_matches(" by").trim_end_matches(" due").trim();
            item.text = title.to_string();
            item.due = Some(event.start.date());
            item.at = if event.all_day { None } else { Some(event.start.time()) };
        }
    }
    Ok(item)
}

fn file(app: &App) -> PathBuf {
    util::expand(&app.settings.lock().unwrap().text("todo.file"))
}

pub fn read(app: &App) -> Vec<Item> {
    fs::read_to_string(file(app)).unwrap_or_default().lines().filter_map(Item::read).collect()
}

fn save(app: &App, items: &[Item]) -> Result<(), String> {
    let text: String = items.iter().map(|item| item.write() + "\n").collect();
    util::write_atomic(&file(app), text.as_bytes())?;
    publish(app);
    Ok(())
}

/// Sends the list to the shell. "place" is the line it's on, for changing it.
pub fn publish(app: &App) {
    let now = Local::now().naive_local();
    let mut list: Vec<(usize, Item)> = read(app).into_iter().enumerate().collect();
    // Open ones first, then what's due soonest. Important ones win a tie.
    list.sort_by_key(|(place, item)| (item.done.is_some(), item.due.is_none(), item.deadline(), !item.important, *place));
    let list: Vec<Value> = list
        .into_iter()
        .map(|(place, item)| {
            json!({
                "place": place,
                "text": item.text,
                "done": item.done.is_some(),
                "due": item.due.map(|day| day.to_string()),
                "at": item.at.map(|time| time.format("%H:%M").to_string()),
                "important": item.important,
                "late": item.done.is_none() && item.deadline().is_some_and(|end| end < now),
            })
        })
        .collect();
    app.hub.publish("todo", Value::Array(list));
}

/// Changes one line. The text has to match too, in case the file changed
/// in another app since you saw it.
fn change(app: &App, place: u64, text: &str, how: impl FnOnce(&mut Vec<Item>, usize) -> Result<(), String>) -> Result<(), String> {
    let mut items = read(app);
    let place = place as usize;
    if items.get(place).is_none_or(|item| item.text != text) {
        publish(app);
        return Err("The list changed in another app. Try again.".into());
    }
    how(&mut items, place)?;
    save(app, &items)
}

pub fn run(app: &App, cmd: &str, args: &Value) -> Result<Value, String> {
    let text = args["text"].as_str().unwrap_or("");
    let place = args["place"].as_u64().unwrap_or(u64::MAX);
    match cmd {
        "todo.add" => {
            let item = understand(text, Local::now().naive_local())?;
            let mut items = read(app);
            items.push(item.clone());
            save(app, &items)?;
            return Ok(json!({ "text": item.text, "due": item.due.map(|day| day.to_string()), "at": item.at.map(|time| time.format("%H:%M").to_string()) }));
        }
        "todo.done" => change(app, place, text, |items, place| {
            let done = args["done"].as_bool().unwrap_or(true);
            items[place].done = done.then(|| Local::now().date_naive());
            Ok(())
        })?,
        "todo.important" => change(app, place, text, |items, place| {
            items[place].important = args["on"].as_bool().unwrap_or(!items[place].important);
            Ok(())
        })?,
        "todo.edit" => change(app, place, text, |items, place| {
            let mut new = understand(args["to"].as_str().unwrap_or(""), Local::now().naive_local())?;
            let old = &items[place];
            // Without a new day, it keeps the one it had.
            if new.due.is_none() {
                (new.due, new.at) = (old.due, old.at);
            }
            (new.made, new.done, new.important, new.other) = (old.made, old.done, old.important || new.important, old.other.clone());
            items[place] = new;
            Ok(())
        })?,
        "todo.delete" => change(app, place, text, |items, place| {
            items.remove(place);
            Ok(())
        })?,
        "todo.clear" => {
            let mut items = read(app);
            items.retain(|item| item.done.is_none());
            save(app, &items)?;
        }
        _ => return Err(format!("There's no command called {cmd}.")),
    }
    Ok(Value::Null)
}

/// Runs every minute. Says what's due now, and throws away old finished things.
pub fn check(app: &App, told: &mut Vec<String>) {
    let (remind, keep) = {
        let settings = app.settings.lock().unwrap();
        (settings.flag("todo.remind"), settings.number("todo.keep_days") as i64)
    };
    let now = Local::now().naive_local();
    let mut items = read(app);
    if remind {
        for item in items.iter().filter(|item| item.done.is_none()) {
            // Without a time it's said at nine in the morning.
            let Some(day) = item.due else { continue };
            let when = day.and_time(item.at.unwrap_or(NaiveTime::from_hms_opt(9, 0, 0).unwrap_or_default()));
            let late = (now - when).num_minutes();
            let name = item.write();
            if (0..3).contains(&late) && !told.contains(&name) {
                told.push(name);
                app.hub.event("todo_due", json!({ "text": item.text }));
            }
        }
    }
    let before = items.len();
    items.retain(|item| keep == 0 || item.done.is_none_or(|day| (now.date() - day).num_days() < keep));
    if items.len() != before {
        save(app, &items).ok();
    } else {
        // Something may have become late, or changed in another app.
        publish(app);
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn now() -> NaiveDateTime {
        date("2026-12-31").unwrap().and_hms_opt(13, 0, 0).unwrap()
    }

    #[test]
    fn lines_stay_the_same() {
        for line in [
            "Buy milk",
            "(A) 2026-12-30 Buy milk due:2027-01-02 at:14:00",
            "(B) Call mum rec:1w",
            "x 2026-12-31 2026-12-30 Read http://example.com/a",
            "x 2026-12-31 2026-12-30 Pay rent due:2027-01-01 pri:A",
        ] {
            assert_eq!(Item::read(line).unwrap().write(), line);
        }
        assert_eq!(Item::read("   "), None);
        assert_eq!(Item::read("x"), Item::read("x"));
    }

    #[test]
    fn understands_words() {
        let item = understand("buy milk tomorrow", now()).unwrap();
        assert_eq!((item.text.as_str(), item.due, item.at), ("buy milk", date("2027-01-01"), None));
        let item = understand("essay by friday 5pm !", now()).unwrap();
        assert_eq!((item.text.as_str(), item.due, item.important), ("essay", date("2027-01-01"), true));
        assert_eq!(item.at, NaiveTime::from_hms_opt(17, 0, 0));
        let item = understand("water the plants", now()).unwrap();
        assert_eq!((item.text.as_str(), item.due), ("water the plants", None));
        let item = understand("laundry today", now()).unwrap();
        assert_eq!((item.text.as_str(), item.due), ("laundry", date("2026-12-31")));
        assert!(understand(" ! ", now()).is_err());
    }
}
