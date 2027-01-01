//! Loads, checks and saves waxwing.toml.
//!
//! The list of settings lives in data/settings.json. Anything the user hasn't
//! written in their file uses the default from that list.

use crate::util;
use serde_json::{json, Map, Value};
use std::collections::BTreeMap;
use std::fs;
use std::path::PathBuf;
use toml_edit::{DocumentMut, ImDocument, Item, Table};

const SCHEMA: &str = include_str!("../../../data/settings.json");

pub struct Settings {
    path: PathBuf,
    pub schema: Vec<Value>,
    /// What the user wrote, by full name: "bar.height" -> 34
    changed: BTreeMap<String, Value>,
    /// Problems from the last load, shown in the Settings app.
    pub problems: Vec<String>,
}

impl Settings {
    pub fn new(path: PathBuf) -> Settings {
        let schema: Vec<Value> = serde_json::from_str(SCHEMA).expect("settings.json is broken");
        let mut settings = Settings { path, schema, changed: BTreeMap::new(), problems: Vec::new() };
        settings.load();
        settings
    }

    fn info(&self, key: &str) -> Option<&Value> {
        self.schema.iter().find(|item| item["key"] == key)
    }

    /// Reads the file again. If it's broken, the old settings stay.
    pub fn load(&mut self) {
        self.problems.clear();
        let text = match fs::read_to_string(&self.path) {
            Ok(text) => upgrade(text),
            Err(_) => {
                self.changed.clear();
                return;
            }
        };
        let document = match ImDocument::parse(text.as_str()) {
            Ok(document) => document,
            Err(error) => {
                let line = error.span().map(|span| line_number(&text, span.start)).unwrap_or(0);
                let what = error.message().lines().next().unwrap_or("").to_string();
                self.problems.push(format!("waxwing.toml line {line}: {what}. Your last good settings are still in use."));
                return;
            }
        };

        let mut found = BTreeMap::new();
        let mut problems = Vec::new();
        self.walk("", document.as_table(), &text, &mut found, &mut problems);
        self.changed = found;
        self.problems = problems;
    }

    /// Goes through a table and its sub-tables and collects the settings.
    fn walk(&self, prefix: &str, table: &Table, text: &str, found: &mut BTreeMap<String, Value>, problems: &mut Vec<String>) {
        for (name, item) in table.iter() {
            let key = if prefix.is_empty() { name.to_string() } else { format!("{prefix}.{name}") };
            let line = item.span().map(|span| line_number(text, span.start)).unwrap_or(0);

            if let Some(info) = self.info(&key) {
                let value = item_to_json(item);
                match check(info, &value) {
                    Ok(good) => {
                        found.insert(key, good);
                    }
                    Err(why) => problems.push(format!("waxwing.toml line {line}: {key} {why}. Using the default.")),
                }
            } else if let Some(sub) = item.as_table() {
                self.walk(&key, sub, text, found, problems);
            } else {
                problems.push(format!("waxwing.toml line {line}: there's no setting called {key}."));
            }
        }
    }

    pub fn get(&self, key: &str) -> Value {
        if let Some(value) = self.changed.get(key) {
            return value.clone();
        }
        self.info(key).map(|info| info["default"].clone()).unwrap_or(Value::Null)
    }

    // Shortcuts so other files don't have to deal with JSON types.
    pub fn text(&self, key: &str) -> String {
        self.get(key).as_str().unwrap_or("").to_string()
    }
    pub fn flag(&self, key: &str) -> bool {
        self.get(key).as_bool().unwrap_or(false)
    }
    pub fn number(&self, key: &str) -> f64 {
        self.get(key).as_f64().unwrap_or(0.0)
    }
    pub fn list(&self, key: &str) -> Vec<String> {
        let value = self.get(key);
        let items = value.as_array().cloned().unwrap_or_default();
        items.iter().filter_map(|item| item.as_str().map(String::from)).collect()
    }

    /// Every setting with its current value. This is what the shell gets.
    pub fn all(&self) -> Value {
        let mut map = Map::new();
        for item in &self.schema {
            let key = item["key"].as_str().unwrap_or("");
            map.insert(key.to_string(), self.get(key));
        }
        Value::Object(map)
    }

    pub fn changed_keys(&self) -> Vec<String> {
        self.changed.keys().cloned().collect()
    }

    /// Changes one setting and saves the file, keeping comments and order.
    pub fn set(&mut self, key: &str, value: &Value) -> Result<(), String> {
        let info = self.info(key).ok_or(format!("There's no setting called {key}."))?;
        let value = check(info, value).map_err(|why| format!("{key} {why}."))?;
        if value == self.get(key) {
            return Ok(());
        }
        self.edit(key, Some(&value))?;
        self.changed.insert(key.to_string(), value);
        Ok(())
    }

    /// Takes a setting out of the file so it goes back to the default.
    /// Like set, but the normal value isn't written down. That way Settings
    /// doesn't say it's changed.
    pub fn change(&mut self, key: &str, value: &Value) -> Result<(), String> {
        if self.normal(key) == *value { self.reset(key) } else { self.set(key, value) }
    }

    /// The value a setting comes with.
    pub fn normal(&self, key: &str) -> Value {
        self.schema.iter().find(|item| item["key"] == key).map(|item| item["default"].clone()).unwrap_or(Value::Null)
    }

    pub fn reset(&mut self, key: &str) -> Result<(), String> {
        self.info(key).ok_or(format!("There's no setting called {key}."))?;
        self.edit(key, None)?;
        self.changed.remove(key);
        Ok(())
    }

    fn edit(&mut self, key: &str, value: Option<&Value>) -> Result<(), String> {
        let text = upgrade(fs::read_to_string(&self.path).unwrap_or_default());
        let mut document: DocumentMut = text
            .parse()
            .map_err(|_| "waxwing.toml has a mistake in it, so nothing was saved. Fix it first.".to_string())?;

        let (section, name) = key.rsplit_once('.').unwrap_or(("", key));
        let mut table = document.as_table_mut();
        if !section.is_empty() {
            if !table.contains_key(section) {
                table.insert(section, Item::Table(Table::new()));
            }
            table = table[section].as_table_mut().ok_or(format!("[{section}] isn't a section in waxwing.toml."))?;
        }
        match value {
            Some(value) => {
                let mut item = json_to_item(value);
                // Keep a comment that's on the same line.
                if let (Some(old), Some(new)) = (table.get(name).and_then(|i| i.as_value()), item.as_value_mut()) {
                    *new.decor_mut() = old.decor().clone();
                }
                table[name] = item;
            }
            None => {
                table.remove(name);
                // Don't leave an empty [section] behind.
                if table.is_empty() && !section.is_empty() {
                    document.as_table_mut().remove(section);
                }
            }
        }
        self.backup();
        // A new file gets a short explanation at the top.
        let start = if self.path.exists() { "" } else { STARTER };
        util::write_atomic(&self.path, format!("{start}{document}").as_bytes())
    }

    /// Keeps the last five versions, in case something goes wrong.
    fn backup(&self) {
        let folder = waxwing_proto::state_dir().join("settings-backups");
        if fs::create_dir_all(&folder).is_err() || !self.path.exists() {
            return;
        }
        let name = |number: usize| folder.join(format!("waxwing.toml.{number}"));
        for number in (1..5).rev() {
            fs::rename(name(number), name(number + 1)).ok();
        }
        fs::copy(&self.path, name(1)).ok();
    }
}

const STARTER: &str = "# Waxwing settings. The Settings app edits this file too, and keeps your comments.\n# Every setting is listed in docs/settings.md, or run: waxwing get\n\n";

/// Changes settings from older versions into the new ones. Your file itself
/// only changes the next time something gets saved.
fn upgrade(text: String) -> String {
    // Before 0.5 dripping was one of the bar's shapes. Now it has a switch.
    if !text.contains("\"drips\"") {
        return text;
    }
    let Ok(mut document) = text.parse::<DocumentMut>() else { return text };
    let Some(bar) = document.get_mut("bar").and_then(|item| item.as_table_like_mut()) else { return text };
    if bar.get("style").and_then(|item| item.as_str()) != Some("drips") {
        return text;
    }
    bar.remove("style");
    bar.insert("drips", toml_edit::value(true));
    document.to_string()
}

fn line_number(text: &str, position: usize) -> usize {
    text[..position.min(text.len())].matches('\n').count() + 1
}

/// Makes sure a value is the right type and in range.
fn check(info: &Value, value: &Value) -> Result<Value, String> {
    let kind = info["type"].as_str().unwrap_or("");
    match kind {
        "bool" if value.is_boolean() => Ok(value.clone()),
        "bool" => Err("should be true or false".into()),
        "int" | "float" => {
            let number = value.as_f64().ok_or("should be a number")?;
            let low = info["min"].as_f64().unwrap_or(f64::MIN);
            let high = info["max"].as_f64().unwrap_or(f64::MAX);
            if number < low || number > high {
                return Err(format!("should be from {low} to {high}"));
            }
            if kind == "int" {
                Ok(json!(number.round() as i64))
            } else {
                Ok(json!((number * 1000.0).round() / 1000.0))
            }
        }
        "choice" => {
            let options = info["options"].as_array().cloned().unwrap_or_default();
            if options.iter().any(|option| option["value"] == *value) {
                return Ok(value.clone());
            }
            let names: Vec<String> = options.iter().filter_map(|o| o["value"].as_str().map(String::from)).collect();
            Err(format!("should be one of: {}", names.join(", ")))
        }
        "color" => {
            let text = value.as_str().unwrap_or("");
            let good = text.len() == 7 && text.starts_with('#') && text[1..].chars().all(|c| c.is_ascii_hexdigit());
            if good { Ok(value.clone()) } else { Err("should be a colour like #c8515f".into()) }
        }
        "text" | "palette" if value.is_string() => Ok(value.clone()),
        "text" | "palette" => Err("should be text in quotes".into()),
        "list" => match value.as_array() {
            Some(items) if items.iter().all(|item| item.is_string()) => Ok(value.clone()),
            _ => Err("should be a list of text, like [\"a\", \"b\"]".into()),
        },
        "tables" => match value.as_array() {
            Some(items) if items.iter().all(|item| item.is_object()) => Ok(value.clone()),
            _ => Err("should be a list of tables".into()),
        },
        "table" if value.is_object() => Ok(value.clone()),
        "table" => Err("should be a table".into()),
        _ => Err("has a type I don't know".into()),
    }
}

fn item_to_json(item: &Item) -> Value {
    if let Some(value) = item.as_value() {
        return value_to_json(value);
    }
    if let Some(table) = item.as_table() {
        return Value::Object(table.iter().map(|(name, item)| (name.to_string(), item_to_json(item))).collect());
    }
    if let Some(tables) = item.as_array_of_tables() {
        let all = tables.iter().map(|table| {
            Value::Object(table.iter().map(|(name, item)| (name.to_string(), item_to_json(item))).collect())
        });
        return Value::Array(all.collect());
    }
    Value::Null
}

fn value_to_json(value: &toml_edit::Value) -> Value {
    use toml_edit::Value as T;
    match value {
        T::String(text) => json!(text.value()),
        T::Integer(number) => json!(number.value()),
        T::Float(number) => json!(number.value()),
        T::Boolean(flag) => json!(flag.value()),
        T::Datetime(date) => json!(date.value().to_string()),
        T::Array(items) => Value::Array(items.iter().map(value_to_json).collect()),
        T::InlineTable(table) => Value::Object(table.iter().map(|(name, v)| (name.to_string(), value_to_json(v))).collect()),
    }
}

fn json_to_item(value: &Value) -> Item {
    Item::Value(json_to_value(value))
}

fn json_to_value(value: &Value) -> toml_edit::Value {
    match value {
        Value::Bool(flag) => (*flag).into(),
        Value::Number(number) => match number.as_i64() {
            Some(whole) => whole.into(),
            None => number.as_f64().unwrap_or(0.0).into(),
        },
        Value::Array(items) => {
            let mut array = toml_edit::Array::new();
            for item in items {
                array.push(json_to_value(item));
            }
            array.into()
        }
        Value::Object(map) => {
            let mut table = toml_edit::InlineTable::new();
            for (name, value) in map {
                table.insert(name, json_to_value(value));
            }
            table.into()
        }
        Value::String(text) => text.as_str().into(),
        Value::Null => "".into(),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn temp_file(name: &str, text: &str) -> PathBuf {
        let path = std::env::temp_dir().join(format!("waxwing-test-{}-{name}.toml", std::process::id()));
        fs::write(&path, text).unwrap();
        path
    }

    #[test]
    fn old_drips_become_a_switch() {
        let path = temp_file("drips", "# mine\n[bar]\nstyle = \"drips\" # wax\nheight = 40\n");
        let mut settings = Settings::new(path.clone());
        assert!(settings.problems.is_empty(), "{:?}", settings.problems);
        assert!(settings.flag("bar.drips") && settings.text("bar.style") == "plain");
        settings.set("bar.height", &json!(44)).unwrap();
        let text = fs::read_to_string(&path).unwrap();
        assert!(text.contains("# mine") && text.contains("drips = true") && !text.contains("style"), "{text}");
        fs::remove_file(path).ok();
    }

    #[test]
    fn defaults_pass_their_own_checks() {
        let settings = Settings::new(PathBuf::from("/does/not/exist.toml"));
        for item in &settings.schema {
            assert!(check(item, &item["default"]).is_ok(), "bad default for {}", item["key"]);
        }
    }

    #[test]
    fn saving_keeps_comments() {
        let path = temp_file("comments", "# my note\n[bar]\nheight = 40 # tall\nedge = \"top\"\n");
        let mut settings = Settings::new(path.clone());
        assert_eq!(settings.number("bar.height"), 40.0);
        settings.set("bar.height", &json!(44)).unwrap();
        let text = fs::read_to_string(&path).unwrap();
        assert!(text.contains("# my note") && text.contains("height = 44 # tall"), "{text}");
        settings.reset("bar.height").unwrap();
        assert_eq!(settings.number("bar.height"), 34.0);
    }

    #[test]
    fn mistakes_say_which_line() {
        let path = temp_file("mistake", "[bar]\nheight = \"big\"\nedge = \"bottom\"\n");
        let settings = Settings::new(path);
        assert_eq!(settings.text("bar.edge"), "bottom");
        assert_eq!(settings.number("bar.height"), 34.0);
        assert!(settings.problems[0].contains("line 2"), "{:?}", settings.problems);
    }

    #[test]
    fn a_broken_file_keeps_the_old_settings() {
        let path = temp_file("broken", "[bar]\nheight = 50\n");
        let mut settings = Settings::new(path.clone());
        fs::write(&path, "[bar\nheight = 60").unwrap();
        settings.load();
        assert_eq!(settings.number("bar.height"), 50.0);
        assert_eq!(settings.problems.len(), 1);
    }

    #[test]
    fn rules_survive_a_round_trip() {
        let path = temp_file("rules", "");
        let mut settings = Settings::new(path.clone());
        let rules = json!([{ "app": "foot", "floating": true }]);
        settings.set("windows.rules", &rules).unwrap();
        assert_eq!(Settings::new(path).get("windows.rules"), rules);
    }

    #[test]
    fn out_of_range_numbers_are_refused() {
        let mut settings = Settings::new(temp_file("range", ""));
        assert!(settings.set("bar.height", &json!(900)).is_err());
        assert!(settings.set("bar.nothing", &json!(1)).is_err());
    }
}
