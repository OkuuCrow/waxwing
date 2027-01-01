//! Tells GTK and Qt programs which cursor and icons to use.
//!
//! Your other desktops read the same settings. So we write down what was there
//! before, and put it back when Waxwing stops.

use crate::{templates, util};
use serde_json::{json, Map, Value};
use std::fs;
use std::path::PathBuf;

const PLACE: &str = "org.gnome.desktop.interface";

fn notes() -> PathBuf {
    waxwing_proto::state_dir().join("desktop-before.json")
}

fn read_notes() -> Map<String, Value> {
    fs::read_to_string(notes()).ok().and_then(|text| serde_json::from_str(&text).ok()).unwrap_or_default()
}

fn save_notes(before: &Map<String, Value>) {
    if before.is_empty() {
        fs::remove_file(notes()).ok();
    } else {
        util::write_atomic(&notes(), Value::Object(before.clone()).to_string().as_bytes()).ok();
    }
}

/// Sets "cursor-theme", "cursor-size" or "icon-theme". None puts the old one back.
pub fn tell(name: &str, value: Option<String>) {
    let mut before = read_notes();
    match value {
        Some(value) => {
            if !before.contains_key(name) {
                // Without gsettings there's nothing to tell.
                let Some(old) = util::output_of("gsettings", &["get", PLACE, name]) else { return };
                before.insert(name.into(), json!(old.trim()));
                if name == "icon-theme" {
                    before.insert("qt".into(), json!(qt_icons(None)));
                }
                save_notes(&before);
            }
            let quoted = if name == "cursor-size" { value.clone() } else { format!("'{}'", value.replace(['\'', '\\'], "")) };
            util::output_of("gsettings", &["set", PLACE, name, &quoted]);
            if name == "icon-theme" {
                qt_icons(Some(&value));
            }
        }
        None => {
            if let Some(old) = before.remove(name) {
                util::output_of("gsettings", &["set", PLACE, name, old.as_str().unwrap_or("")]);
                if name == "icon-theme" {
                    let old = before.remove("qt");
                    qt_icons(Some(old.as_ref().and_then(|old| old.as_str()).unwrap_or("")));
                }
                save_notes(&before);
            }
        }
    }
}

pub fn put_back() {
    for name in ["cursor-theme", "cursor-size", "icon-theme"] {
        tell(name, None);
    }
}

/// Qt programs ask qt6ct. Answers with the theme that's in its file, and
/// changes it if you give a new one.
fn qt_icons(new: Option<&str>) -> String {
    let file = waxwing_proto::config_dir().with_file_name("qt6ct").join("qt6ct.conf");
    let text = fs::read_to_string(&file).unwrap_or_default();
    let old = text.lines().find_map(|line| line.strip_prefix("icon_theme=")).unwrap_or("").to_string();
    if let Some(new) = new.filter(|new| *new != old && util::has_program("qt6ct")) {
        let line = format!("icon_theme={}", new.replace(['\n', '\r'], ""));
        util::write_atomic(&file, templates::insert(&text, &line, &json!({ "section": "[Appearance]", "set": "icon_theme=" })).as_bytes()).ok();
    }
    old
}
