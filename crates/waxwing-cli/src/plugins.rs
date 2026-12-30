//! Turning plugins on and off, and making new ones.

use crate::talk::{ask, items, say, say_json, tell, text, Done};
use serde_json::{json, Value};
use std::fs;

const TEMPLATE: &str = include_str!("plugin-template.qml");

fn all() -> Result<Value, String> {
    ask("plugins.list", json!({}))
}

fn uses(plugin: &Value) -> String {
    let list: Vec<&str> = items(&plugin["uses"]).iter().filter_map(|word| word.as_str()).collect();
    if list.is_empty() { "nothing special".to_string() } else { list.join(", ") }
}

pub fn list(as_json: bool) -> Done {
    let plugins = all()?;
    if as_json {
        say_json(&plugins);
        return Ok(());
    }
    if items(&plugins).is_empty() {
        say("No plugins yet. Make one with: waxwing plugin new my-first-plugin");
    }
    for plugin in items(&plugins) {
        let state = if plugin["on"] == true { "on" } else { "off" };
        say(format!("{:<20} {state:<4} {} ({})", text(plugin, "id"), text(plugin, "about"), text(plugin, "kind")));
    }
    Ok(())
}

pub fn switch(id: &str, on: bool) -> Done {
    let plugins = all()?;
    let plugin = items(&plugins).iter().find(|plugin| plugin["id"] == id);
    // A deleted plugin can still be switched off.
    if plugin.is_none() && on {
        return Err(format!("There's no plugin called {id}. See them with: waxwing plugin list"));
    }
    let mut enabled = ask("get", json!({ "key": "plugins.enabled" }))?.as_array().cloned().unwrap_or_default();
    enabled.retain(|name| name != id);
    if on {
        enabled.push(json!(id));
    }
    tell("set", json!({ "key": "plugins.enabled", "value": enabled }))?;
    match plugin {
        Some(plugin) if on => {
            say(format!("{id} is on. It says it uses: {}.", uses(plugin)));
            say(format!("Plugins can do anything you can, so only keep ones you trust. The code is in {}.", text(plugin, "path")));
            if text(plugin, "kind") == "bar" {
                show_how_to_place(id)?;
            }
        }
        _ => say(format!("{id} is off.")),
    }
    Ok(())
}

/// Bar widgets only show up after you give them a place.
fn show_how_to_place(id: &str) -> Done {
    let widget = format!("plugin:{id}");
    let settings = ask("get", json!({}))?;
    let sides = ["bar.left", "bar.center", "bar.right"];
    if sides.iter().any(|side| items(&settings[side]).contains(&json!(widget))) {
        return Ok(());
    }
    let mut right: Vec<&str> = items(&settings["bar.right"]).iter().filter_map(|name| name.as_str()).collect();
    right.insert(0, &widget);
    say(format!("To put it on the bar: waxwing set bar.right {}", right.join(",")));
    Ok(())
}

/// "My Clock!" becomes "my-clock", which is safe for a folder name.
fn make_id(name: &str) -> String {
    let dashes: String = name.to_lowercase().chars().map(|letter| if letter.is_ascii_alphanumeric() { letter } else { '-' }).collect();
    dashes.split('-').filter(|word| !word.is_empty()).collect::<Vec<_>>().join("-")
}

fn describe(id: &str, name: &str) -> String {
    let name = name.replace(['"', '\\', '\n'], "");
    format!(
        "id = \"{id}\"\n\
         name = \"{name}\"\n\
         about = \"Counts how often you click it\"\n\
         # What it adds: \"bar\" or \"panel\"\n\
         kind = \"bar\"\n\
         # What it needs, so people know before turning it on. Like [\"network\", \"files\"]\n\
         uses = []\n"
    )
}

pub fn new(name: &str) -> Done {
    let id = make_id(name);
    if id.is_empty() {
        return Err("The name needs at least one letter from a to z.".to_string());
    }
    let folder = waxwing_proto::config_dir().join("plugins").join(&id);
    if folder.exists() {
        return Err(format!("{} is already there. Pick another name.", folder.display()));
    }
    fs::create_dir_all(&folder)
        .and_then(|_| fs::write(folder.join("plugin.toml"), describe(&id, name)))
        .and_then(|_| fs::write(folder.join("Main.qml"), TEMPLATE))
        .map_err(|e| format!("Couldn't write in {}: {e}", folder.display()))?;
    say(format!("Made a small bar widget in {}.", folder.display()));
    say(format!("Turn it on with: waxwing plugin on {id}"));
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn names_become_safe() {
        assert_eq!(make_id("My Clock!"), "my-clock");
        assert_eq!(make_id("../../etc"), "etc");
        assert_eq!(make_id("!!!"), "");
    }

    #[test]
    fn the_description_cant_be_broken_by_a_name() {
        let text = describe("a", "bad\"\nkind = \"panel");
        assert_eq!(text.lines().filter(|line| line.starts_with("kind")).count(), 1);
    }
}
