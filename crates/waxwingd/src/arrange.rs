//! Saves which apps are on a workspace and how they're lined up, so you can
//! get the whole thing back later. We call that an arrangement.

use crate::app::App;
use crate::windows::{self, Starter};
use crate::{niri, util};
use serde_json::{json, Value};
use std::fs;
use std::path::PathBuf;
use std::sync::Arc;
use std::time::{Duration, Instant};

fn folder() -> PathBuf {
    waxwing_proto::config_dir().join("arrangements")
}

/// Turns a name into a file. Only the last part counts, so "../x" can't
/// end up somewhere else.
fn file(name: &str) -> Result<PathBuf, String> {
    let name = name.trim();
    if name.is_empty() || name.contains('/') || name.starts_with('.') {
        return Err("Give it a simple name, like homework.".into());
    }
    Ok(folder().join(format!("{name}.json")))
}

pub fn list() -> Vec<Value> {
    let mut found: Vec<Value> = fs::read_dir(folder())
        .into_iter()
        .flatten()
        .flatten()
        .filter_map(|entry| {
            let saved: Value = serde_json::from_str(&fs::read_to_string(entry.path()).ok()?).ok()?;
            let apps: Vec<&Value> = saved["windows"].as_array()?.iter().map(|w| &w["app"]).collect();
            Some(json!({ "name": entry.path().file_stem()?.to_string_lossy(), "apps": apps }))
        })
        .collect();
    found.sort_by_key(|item| item["name"].as_str().unwrap_or("").to_lowercase());
    found
}

/// Works out what to save from what niri told us.
fn describe(windows: &[Value], workspace: &Value, screen_width: f64) -> Vec<Value> {
    let mut here: Vec<&Value> = windows.iter().filter(|w| w["workspace_id"] == *workspace).collect();
    // Column first, then row. Floating windows have no column, so they go last.
    here.sort_by_key(|w| {
        let at = &w["layout"]["pos_in_scrolling_layout"];
        (at[0].as_u64().unwrap_or(9999), at[1].as_u64().unwrap_or(0))
    });
    here.iter()
        .map(|w| {
            let at = &w["layout"]["pos_in_scrolling_layout"];
            let width = w["layout"]["tile_size"][0].as_f64().unwrap_or(0.0) / screen_width.max(1.0) * 100.0;
            json!({ "id": w["id"], "app": w["app_id"], "column": at[0], "row": at[1], "width": width.round(), "floating": w["is_floating"] })
        })
        .collect()
}

pub fn save(app: &App, name: &str) -> Result<usize, String> {
    let file = file(name)?;
    let outputs = app.hub.get("outputs");
    let mut found = {
        let world = app.world.lock().unwrap();
        let here = world.workspaces.iter().find(|w| w["is_focused"] == true).ok_or("niri didn't say which workspace you're on.")?;
        let width = outputs[here["output"].as_str().unwrap_or("")]["logical"]["width"].as_f64().unwrap_or(1920.0);
        describe(&world.windows, &here["id"], width)
    };
    if found.is_empty() {
        return Err("This workspace is empty, so there's nothing to save.".into());
    }
    let memory = app.windows.lock().unwrap();
    for window in &mut found {
        let starter = window["id"].as_u64().and_then(|id| memory.starter(id));
        window["command"] = json!(starter.map(|s| s.command).unwrap_or_default());
        window.as_object_mut().unwrap().remove("id");
    }
    drop(memory);
    util::write_atomic(&file, serde_json::to_string_pretty(&json!({ "windows": found })).unwrap_or_default().as_bytes())?;
    Ok(found.len())
}

pub fn delete(name: &str) -> Result<(), String> {
    fs::remove_file(file(name)?).map_err(|_| format!("There's no arrangement called {name}."))
}

/// Opens a saved arrangement on a new workspace. The apps start one after
/// another, because niri puts each new window next to the last one.
pub fn open(app: &Arc<App>, name: &str) -> Result<(), String> {
    let text = fs::read_to_string(file(name)?).map_err(|_| format!("There's no arrangement called {name}."))?;
    let saved: Value = serde_json::from_str(&text).map_err(|_| "That arrangement's file is damaged.")?;
    let wanted = saved["windows"].as_array().cloned().unwrap_or_default();

    let workspace = app.empty_workspace()?;
    niri::action("FocusWorkspace", json!({ "reference": { "Id": workspace } }))?;
    // Two workspaces can't have the same name. If one does already, go without.
    niri::action("SetWorkspaceName", json!({ "name": name.trim(), "workspace": { "Id": workspace } })).ok();

    let (app, name) = (app.clone(), name.to_string());
    std::thread::spawn(move || {
        let mut missing = Vec::new();
        for window in &wanted {
            let id = start_and_wait(&app, window);
            match id {
                Some(id) => put_in_place(&app, id, window, &workspace),
                None => missing.push(window["app"].as_str().unwrap_or("?").to_string()),
            }
        }
        if !missing.is_empty() {
            app.hub.event("error", json!({ "text": format!("{} didn't open for \"{name}\".", missing.join(", ")) }));
        }
    });
    Ok(())
}

/// Starts one app and answers with its new window, if one shows up in time.
fn start_and_wait(app: &App, window: &Value) -> Option<u64> {
    let name = window["app"].as_str().unwrap_or("").to_string();
    let ids = |app: &App| -> Vec<u64> {
        let world = app.world.lock().unwrap();
        world.windows.iter().filter(|w| w["app_id"] == name.as_str()).filter_map(|w| w["id"].as_u64()).collect()
    };
    let before = ids(app);
    let command = window["command"].as_array().cloned().unwrap_or_default().iter().filter_map(|part| part.as_str().map(String::from)).collect();
    windows::start_again(&Starter { app: name.clone(), command }).ok()?;
    let started = Instant::now();
    while started.elapsed() < Duration::from_secs(12) {
        std::thread::sleep(Duration::from_millis(150));
        if let Some(new) = ids(app).into_iter().find(|id| !before.contains(id)) {
            return Some(new);
        }
    }
    None
}

fn put_in_place(app: &App, id: u64, window: &Value, workspace: &Value) {
    // You might have gone to another workspace while this was starting.
    let elsewhere = {
        let world = app.world.lock().unwrap();
        world.windows.iter().find(|w| w["id"] == id).is_some_and(|w| w["workspace_id"] != *workspace)
    };
    if elsewhere {
        niri::action("MoveWindowToWorkspace", json!({ "window_id": id, "reference": { "Id": workspace }, "focus": false })).ok();
    }
    if window["floating"] == true {
        niri::action("MoveWindowToFloating", json!({ "id": id })).ok();
        return;
    }
    if window["row"].as_u64().unwrap_or(1) > 1 {
        // It was under another window, so put it in the column on its left.
        niri::action("ConsumeOrExpelWindowLeft", json!({ "id": id })).ok();
    } else if let Some(width) = window["width"].as_f64().filter(|w| *w > 5.0) {
        niri::action("SetWindowWidth", json!({ "id": id, "change": { "SetProportion": width } })).ok();
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn saves_columns_in_order() {
        let window = |id: u64, app: &str, column: u64, row: u64| {
            json!({ "id": id, "app_id": app, "workspace_id": 3, "is_floating": false,
                "layout": { "pos_in_scrolling_layout": [column, row], "tile_size": [960.0, 1000.0] } })
        };
        let mut all = vec![window(1, "c", 2, 1), window(2, "b", 1, 2), window(3, "a", 1, 1)];
        all.push(json!({ "id": 4, "app_id": "other", "workspace_id": 9, "layout": {} }));
        let saved = describe(&all, &json!(3), 1920.0);
        let names: Vec<&str> = saved.iter().map(|w| w["app"].as_str().unwrap()).collect();
        assert_eq!(names, ["a", "b", "c"]);
        assert_eq!(saved[0]["width"], 50.0);
    }

    #[test]
    fn names_stay_in_the_folder() {
        assert!(file("../../.bashrc").is_err() && file("").is_err() && file(".hidden").is_err());
        assert!(file("homework").unwrap().ends_with("arrangements/homework.json"));
    }
}
