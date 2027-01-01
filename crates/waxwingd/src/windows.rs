//! Remembers things about windows that niri doesn't: what you closed last,
//! which windows follow you around, and where the little video window was.

use crate::app::App;
use crate::{niri, util};
use serde_json::{json, Value};
use std::collections::HashMap;
use std::fs;
use std::path::PathBuf;
use std::sync::Arc;
use std::time::Duration;

/// How to start an app again: its app id, and the command it was started with.
#[derive(Clone, Debug, PartialEq)]
pub struct Starter {
    pub app: String,
    pub command: Vec<String>,
}

#[derive(Default)]
pub struct Memory {
    starters: HashMap<u64, Starter>,
    closed: Vec<Starter>,
    /// Windows that follow you to every workspace.
    sticky: Vec<u64>,
    /// Sticky ones that were in the strip before. They go back there.
    from_strip: Vec<u64>,
    /// Picture-in-picture windows: x, y, width and height.
    videos: HashMap<u64, [f64; 4]>,
}

/// The command a running program was started with.
pub fn command_of(pid: Option<u64>) -> Vec<String> {
    let Some(pid) = pid else { return Vec::new() };
    let text = fs::read(format!("/proc/{pid}/cmdline")).unwrap_or_default();
    text.split(|byte| *byte == 0).filter(|part| !part.is_empty()).map(|part| String::from_utf8_lossy(part).to_string()).collect()
}

/// Finds an app's .desktop file from its window's app id.
fn desktop_file(app: &str) -> Option<PathBuf> {
    let home = std::env::var("XDG_DATA_HOME").unwrap_or_else(|_| util::expand("~/.local/share").to_string_lossy().to_string());
    let system = std::env::var("XDG_DATA_DIRS").unwrap_or_else(|_| "/usr/local/share:/usr/share:/var/lib/flatpak/exports/share".into());
    let wanted = format!("{}.desktop", app.to_lowercase());
    for folder in std::iter::once(home.as_str()).chain(system.split(':')) {
        let entries = fs::read_dir(PathBuf::from(folder).join("applications")).into_iter().flatten().flatten();
        for entry in entries {
            if entry.file_name().to_string_lossy().to_lowercase() == wanted {
                return Some(entry.path());
            }
        }
    }
    None
}

/// Starts an app again. The .desktop file is best, because it also works for
/// Flatpaks. The old command is the backup plan.
pub fn start_again(starter: &Starter) -> Result<(), String> {
    if let Some(file) = desktop_file(&starter.app) {
        if util::start("gio", &["launch", &file.to_string_lossy()]) {
            return Ok(());
        }
    }
    let args: Vec<&str> = starter.command.iter().map(|part| part.as_str()).collect();
    match args.split_first() {
        Some((program, rest)) if util::start(program, rest) => Ok(()),
        _ => Err(format!("Couldn't work out how to start {}.", starter.app)),
    }
}

/// Browsers all use one of these as the title.
fn is_little_video(window: &Value) -> bool {
    let title = window["title"].as_str().unwrap_or("").to_lowercase();
    title == "picture-in-picture" || title == "picture in picture"
}

/// Where a floating window is: x, y, width, height.
fn place(window: &Value) -> Option<[f64; 4]> {
    let layout = &window["layout"];
    let (at, size) = (&layout["tile_pos_in_workspace_view"], &layout["window_size"]);
    Some([at[0].as_f64()?, at[1].as_f64()?, size[0].as_f64()?, size[1].as_f64()?])
}

fn video_file() -> PathBuf {
    waxwing_proto::state_dir().join("little-video.json")
}

impl Memory {
    /// Call this before the world changes, while a closing window is still known.
    pub fn before(&mut self, event: &Value) {
        let Some(id) = event["WindowClosed"]["id"].as_u64() else { return };
        self.sticky.retain(|other| *other != id);
        self.from_strip.retain(|other| *other != id);
        if let Some(starter) = self.starters.remove(&id) {
            self.closed.push(starter);
            // Ten is plenty.
            if self.closed.len() > 10 {
                self.closed.remove(0);
            }
        }
        if let Some(place) = self.videos.remove(&id) {
            util::write_atomic(&video_file(), json!(place).to_string().as_bytes()).ok();
        }
    }

    /// Learns about new windows. Returns new little video windows, which
    /// should go back to where the last one was.
    fn learn(&mut self, windows: &[Value]) -> Vec<u64> {
        let mut new_videos = Vec::new();
        for window in windows {
            let Some(id) = window["id"].as_u64() else { continue };
            self.starters.entry(id).or_insert_with(|| Starter {
                app: window["app_id"].as_str().unwrap_or("").to_string(),
                command: command_of(window["pid"].as_u64()),
            });
            if is_little_video(window) {
                if let Some(place) = place(window) {
                    if self.videos.insert(id, place).is_none() {
                        new_videos.push(id);
                    }
                }
            }
        }
        new_videos
    }

    pub fn starter(&self, id: u64) -> Option<Starter> {
        self.starters.get(&id).cloned()
    }

    pub fn is_sticky(&self, id: u64) -> bool {
        self.sticky.contains(&id)
    }
}

/// Call this after every event from niri.
pub fn after(app: &Arc<App>, event: &Value) {
    let interesting = ["WindowsChanged", "WindowOpenedOrChanged", "WindowLayoutsChanged"].iter().any(|name| event.get(name).is_some());
    if interesting {
        let windows = app.world.lock().unwrap().windows.clone();
        // Read the old place before the new window can overwrite it.
        let old: Option<[f64; 4]> = fs::read_to_string(video_file()).ok().and_then(|text| serde_json::from_str(&text).ok());
        let new_videos = app.windows.lock().unwrap().learn(&windows);
        for id in new_videos {
            let app = app.clone();
            std::thread::spawn(move || {
                if let Some(old) = old {
                    put_video_back(&app, id, old);
                }
                if app.settings.lock().unwrap().flag("windows.video_follows") {
                    set_sticky(&app, id, true).ok();
                }
            });
        }
    }
    if event["WorkspaceActivated"]["focused"] == true {
        bring_sticky(app, &event["WorkspaceActivated"]["id"]);
    }
}

fn put_video_back(app: &App, id: u64, old: [f64; 4]) {
    // Let the window settle first.
    std::thread::sleep(Duration::from_millis(250));
    niri::action("MoveWindowToFloating", json!({ "id": id })).ok();
    niri::action("SetWindowWidth", json!({ "id": id, "change": { "SetFixed": old[2] as i64 } })).ok();
    niri::action("SetWindowHeight", json!({ "id": id, "change": { "SetFixed": old[3] as i64 } })).ok();
    std::thread::sleep(Duration::from_millis(250));
    let now = {
        let world = app.world.lock().unwrap();
        world.windows.iter().find(|w| w["id"] == id).and_then(place)
    };
    if let Some(now) = now {
        let by = |i: usize| json!({ "AdjustFixed": old[i] - now[i] });
        niri::action("MoveFloatingWindow", json!({ "id": id, "x": by(0), "y": by(1) })).ok();
    }
}

/// Moves the windows that follow you to the workspace you just went to.
fn bring_sticky(app: &App, workspace: &Value) {
    let sticky = app.windows.lock().unwrap().sticky.clone();
    if sticky.is_empty() {
        return;
    }
    let world = app.world.lock().unwrap();
    let output_of = |id: &Value| world.workspaces.iter().find(|w| w["id"] == *id).map(|w| w["output"].clone());
    let here = output_of(workspace);
    let moving: Vec<u64> = sticky
        .into_iter()
        .filter(|id| {
            let window = world.windows.iter().find(|w| w["id"] == *id);
            // It stays on its own monitor.
            window.is_some_and(|w| w["workspace_id"] != *workspace && output_of(&w["workspace_id"]) == here)
        })
        .collect();
    drop(world);
    for id in moving {
        niri::action("MoveWindowToWorkspace", json!({ "window_id": id, "reference": { "Id": workspace }, "focus": false })).ok();
    }
}

fn set_sticky(app: &App, id: u64, on: bool) -> Result<(), String> {
    if on {
        let in_strip = app.world.lock().unwrap().windows.iter().any(|w| w["id"] == id && w["is_floating"] == false);
        if in_strip {
            app.windows.lock().unwrap().from_strip.push(id);
        }
        niri::action("MoveWindowToFloating", json!({ "id": id }))?;
    } else {
        let mut memory = app.windows.lock().unwrap();
        let place = memory.from_strip.iter().position(|other| *other == id);
        if let Some(place) = place {
            memory.from_strip.remove(place);
            niri::action("MoveWindowToTiling", json!({ "id": id }))?;
        }
    }
    let mut memory = app.windows.lock().unwrap();
    memory.sticky.retain(|other| *other != id);
    if on {
        memory.sticky.push(id);
    }
    app.hub.publish("sticky", json!(memory.sticky));
    Ok(())
}

/// Switches "stay on every workspace" for a window. Answers with the new state.
pub fn toggle_sticky(app: &App, id: Option<u64>) -> Result<bool, String> {
    let id = id.or_else(|| app.focused_window()).ok_or("There's no window to keep around.")?;
    let on = !app.windows.lock().unwrap().is_sticky(id);
    set_sticky(app, id, on)?;
    Ok(on)
}

/// Opens the app you closed last.
pub fn reopen(app: &App) -> Result<String, String> {
    let starter = app.windows.lock().unwrap().closed.pop().ok_or("You haven't closed anything yet.")?;
    start_again(&starter)?;
    Ok(starter.app)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn remembers_what_was_closed() {
        let mut memory = Memory::default();
        memory.learn(&[json!({ "id": 1, "app_id": "foot", "pid": null }), json!({ "id": 2, "app_id": "gimp", "pid": null })]);
        memory.sticky.push(2);
        memory.before(&json!({ "WindowClosed": { "id": 2 } }));
        assert_eq!(memory.closed.last().unwrap().app, "gimp");
        assert!(memory.sticky.is_empty() && memory.starters.len() == 1);
        // Closing something we never saw is fine.
        memory.before(&json!({ "WindowClosed": { "id": 77 } }));
        assert_eq!(memory.closed.len(), 1);
    }

    #[test]
    fn finds_little_videos() {
        let window = json!({ "id": 5, "title": "Picture-in-Picture", "layout": { "tile_pos_in_workspace_view": [10.0, 20.0], "window_size": [400, 225] } });
        let mut memory = Memory::default();
        assert_eq!(memory.learn(std::slice::from_ref(&window)), vec![5]);
        assert!(memory.learn(&[window]).is_empty(), "only new once");
        assert!(!is_little_video(&json!({ "title": "How picture in picture works" })));
    }
}
