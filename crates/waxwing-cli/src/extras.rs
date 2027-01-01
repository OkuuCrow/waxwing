//! Recording, reading the screen, saved workspaces, game mode, hotspot and
//! updates.

use crate::talk::{ask, items, say, say_json, tell, text, topic, Done};
use serde_json::{json, Value};
use std::time::{Duration, Instant};

pub fn record(stop: bool, what: &str) -> Done {
    // The same shortcut starts and stops it.
    if stop || !topic("recording")?.is_null() {
        return tell("record.stop", json!({}));
    }
    let gif = what == "gif";
    tell("record.start", json!({ "what": if gif { "area" } else { what }, "gif": gif }))
}

/// Text or a QR code. waxwingd copies it, we print it too.
pub fn read_screen(cmd: &str) -> Done {
    // This waits for you to drag a box, so it can take longer than usual.
    let found = ask(cmd, json!({}))?;
    say(found.as_str().unwrap_or(""));
    Ok(())
}

pub fn save_workspace(name: &str) -> Done {
    let count = ask("arrangement.save", json!({ "name": name }))?;
    say(format!("Saved {count} windows. Open them again with: waxwing workspace open \"{name}\""));
    Ok(())
}

pub fn list_workspaces(as_json: bool) -> Done {
    let list = ask("arrangement.list", json!({}))?;
    if as_json {
        say_json(&list);
        return Ok(());
    }
    for one in items(&list) {
        let apps: Vec<&str> = items(&one["apps"]).iter().filter_map(Value::as_str).collect();
        say(format!("{}: {}", text(one, "name"), apps.join(", ")));
    }
    if items(&list).is_empty() {
        say("Nothing saved yet. Save this workspace with: waxwing workspace save homework");
    }
    Ok(())
}

pub fn sticky() -> Done {
    let on = ask("sticky", json!({}))? == true;
    say(if on { "This window follows you now." } else { "This window stays where it is now." });
    Ok(())
}

pub fn game(args: Value) -> Done {
    let changes = ask("game", args)?;
    for change in items(&changes) {
        say(change.as_str().unwrap_or(""));
    }
    if items(&changes).is_empty() {
        say("Nothing had to change.");
    }
    Ok(())
}

pub fn hotspot(on: bool) -> Done {
    let hotspot = ask("hotspot", json!({ "on": on }))?;
    if on {
        say(format!("Name: {}\nPassword: {}", text(&hotspot, "name"), text(&hotspot, "password")));
    } else {
        say("The hotspot is off.");
    }
    Ok(())
}

pub fn updates(as_json: bool) -> Done {
    tell("updates.check", json!({}))?;
    let started = Instant::now();
    let mut found = topic("updates")?;
    while found["checking"] == true && started.elapsed() < Duration::from_secs(180) {
        std::thread::sleep(Duration::from_millis(500));
        found = topic("updates")?;
    }
    if as_json {
        say_json(&found);
        return Ok(());
    }
    for list in items(&found["lists"]) {
        let names: Vec<&str> = items(&list["names"]).iter().filter_map(Value::as_str).collect();
        say(format!("{}, {}:\n  {}\n  To install: {}", text(list, "from"), names.len(), names.join(", "), text(list, "install")));
    }
    if found["count"] == 0 {
        say("Everything is up to date.");
    }
    Ok(())
}
