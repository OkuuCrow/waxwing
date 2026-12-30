//! Talks to the niri window manager.
//!
//! niri has a socket that speaks JSON, one message per line. One connection
//! stays open and listens for changes. Commands use a new connection each.
//!
//! This uses plain JSON and not the niri-ipc library, because new niri
//! versions add things all the time and unknown fields should just pass by.

use serde_json::{json, Value};
use std::io::{BufRead, BufReader, Write};
use std::os::unix::net::UnixStream;
use std::time::Duration;

/// Sends one request and returns what's inside "Ok".
pub fn request(message: &Value) -> Result<Value, String> {
    let path = std::env::var("NIRI_SOCKET").map_err(|_| "niri isn't running.".to_string())?;
    let mut stream = UnixStream::connect(path).map_err(|_| "Couldn't reach niri.".to_string())?;
    // Picking a colour or window waits for a click, so give that a while.
    stream.set_read_timeout(Some(Duration::from_secs(60))).ok();
    writeln!(stream, "{message}").map_err(|e| e.to_string())?;
    let mut line = String::new();
    BufReader::new(stream).read_line(&mut line).map_err(|e| e.to_string())?;
    let answer: Value = serde_json::from_str(&line).map_err(|e| e.to_string())?;
    if let Some(error) = answer.get("Err") {
        return Err(format!("niri said: {}", error.as_str().unwrap_or("no")));
    }
    Ok(answer["Ok"].clone())
}

/// Runs an action, like action("FocusWindow", json!({"id": 3})).
pub fn action(name: &str, args: Value) -> Result<Value, String> {
    request(&json!({ "Action": { name: args } }))
}

/// niri's version as two numbers: (26, 12). (0, 0) if we can't tell.
pub fn version() -> (u32, u32) {
    let text = match request(&json!("Version")) {
        Ok(answer) => answer["Version"].as_str().unwrap_or("").to_string(),
        // Not running yet, so ask the program itself.
        Err(_) => crate::util::output_of("niri", &["--version"]).unwrap_or_default(),
    };
    parse_version(&text)
}

fn parse_version(text: &str) -> (u32, u32) {
    // Looks like "26.12 (v26.12)" or "niri 26.04 (8ed0da4)".
    let word = text.split_whitespace().find(|word| word.chars().next().is_some_and(|c| c.is_ascii_digit())).unwrap_or("");
    let mut parts = word.split('.').map(|part| part.parse::<u32>().unwrap_or(0));
    (parts.next().unwrap_or(0), parts.next().unwrap_or(0))
}

/// Everything we know about niri right now.
#[derive(Default)]
pub struct World {
    pub workspaces: Vec<Value>,
    pub windows: Vec<Value>,
    pub casts: Vec<Value>,
    pub overview: bool,
    pub layouts: Value,
    pub config_failed: bool,
}

impl World {
    /// Changes the world to match one event. Returns false if the event
    /// isn't one we know, so the caller can skip telling the shell.
    pub fn apply(&mut self, event: &Value) -> bool {
        let Some((name, data)) = event.as_object().and_then(|map| map.iter().next()) else { return false };
        match name.as_str() {
            "WorkspacesChanged" => {
                self.workspaces = data["workspaces"].as_array().cloned().unwrap_or_default();
                self.workspaces.sort_by_key(|w| (w["output"].as_str().unwrap_or("").to_string(), w["idx"].as_u64()));
            }
            "WorkspaceActivated" => {
                let id = &data["id"];
                let output = self.workspaces.iter().find(|w| w["id"] == *id).map(|w| w["output"].clone());
                for workspace in &mut self.workspaces {
                    if Some(&workspace["output"]) == output.as_ref() {
                        workspace["is_active"] = json!(workspace["id"] == *id);
                    }
                    if data["focused"] == true {
                        workspace["is_focused"] = json!(workspace["id"] == *id);
                    }
                }
            }
            "WorkspaceUrgencyChanged" => update(&mut self.workspaces, &data["id"], "is_urgent", &data["urgent"]),
            "WorkspaceActiveWindowChanged" => {
                update(&mut self.workspaces, &data["workspace_id"], "active_window_id", &data["active_window_id"])
            }
            "WindowsChanged" => self.windows = data["windows"].as_array().cloned().unwrap_or_default(),
            "WindowOpenedOrChanged" => {
                let window = &data["window"];
                if window["is_focused"] == true {
                    for other in &mut self.windows {
                        other["is_focused"] = json!(false);
                    }
                }
                match self.windows.iter_mut().find(|other| other["id"] == window["id"]) {
                    Some(old) => *old = window.clone(),
                    None => self.windows.push(window.clone()),
                }
            }
            "WindowClosed" => self.windows.retain(|window| window["id"] != data["id"]),
            "WindowFocusChanged" => {
                for window in &mut self.windows {
                    window["is_focused"] = json!(window["id"] == data["id"]);
                }
            }
            "WindowFocusTimestampChanged" => update(&mut self.windows, &data["id"], "focus_timestamp", &data["focus_timestamp"]),
            "WindowUrgencyChanged" => update(&mut self.windows, &data["id"], "is_urgent", &data["urgent"]),
            "WindowLayoutsChanged" => {
                for change in data["changes"].as_array().cloned().unwrap_or_default() {
                    update(&mut self.windows, &change[0], "layout", &change[1]);
                }
            }
            "KeyboardLayoutsChanged" => self.layouts = data["keyboard_layouts"].clone(),
            "KeyboardLayoutSwitched" => self.layouts["current_idx"] = data["idx"].clone(),
            "OverviewOpenedOrClosed" => self.overview = data["is_open"] == true,
            "ConfigLoaded" => self.config_failed = data["failed"] == true,
            "CastsChanged" => self.casts = data["casts"].as_array().cloned().unwrap_or_default(),
            "CastStartedOrChanged" => {
                let cast = &data["cast"];
                match self.casts.iter_mut().find(|other| other["stream_id"] == cast["stream_id"]) {
                    Some(old) => *old = cast.clone(),
                    None => self.casts.push(cast.clone()),
                }
            }
            "CastStopped" => self.casts.retain(|cast| cast["stream_id"] != data["stream_id"]),
            _ => return false,
        }
        true
    }

    pub fn to_json(&self) -> Value {
        json!({
            "running": true,
            "workspaces": self.workspaces,
            "windows": self.windows,
            "casts": self.casts,
            "overview": self.overview,
            "layouts": self.layouts,
            "config_failed": self.config_failed,
        })
    }
}

fn update(list: &mut [Value], id: &Value, field: &str, value: &Value) {
    if let Some(item) = list.iter_mut().find(|item| item["id"] == *id) {
        item[field] = value.clone();
    }
}

/// Listens to niri until it quits. Calls the function for every event.
pub fn watch(mut on_event: impl FnMut(&Value)) -> Result<(), String> {
    let path = std::env::var("NIRI_SOCKET").map_err(|_| "niri isn't running.".to_string())?;
    let mut stream = UnixStream::connect(path).map_err(|_| "Couldn't reach niri.".to_string())?;
    writeln!(stream, "\"EventStream\"").map_err(|e| e.to_string())?;
    for line in BufReader::new(stream).lines() {
        let line = line.map_err(|e| e.to_string())?;
        if let Ok(event) = serde_json::from_str::<Value>(&line) {
            on_event(&event);
        }
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn versions() {
        assert_eq!(parse_version("26.12 (v26.12)"), (26, 12));
        assert_eq!(parse_version("niri 26.04 (8ed0da4)"), (26, 4));
        assert_eq!(parse_version("unknown"), (0, 0));
    }

    /// Plays back a real recording from niri 26.12.
    #[test]
    fn replay_a_real_session() {
        let text = include_str!("../../../tests/fixtures/niri-events.jsonl");
        let mut world = World::default();
        for line in text.lines() {
            world.apply(&serde_json::from_str(line).unwrap());
        }
        assert!(!world.workspaces.is_empty());
        let focused: Vec<_> = world.windows.iter().filter(|w| w["is_focused"] == true).collect();
        assert!(focused.len() <= 1);
        // Every window should be on a workspace that still exists.
        for window in &world.windows {
            assert!(world.workspaces.iter().any(|w| w["id"] == window["workspace_id"]));
        }
    }

    #[test]
    fn unknown_events_are_ignored() {
        let mut world = World::default();
        assert!(!world.apply(&json!({ "SomethingFromTheFuture": { "a": 1 } })));
        assert!(!world.apply(&json!("text")));
    }
}
