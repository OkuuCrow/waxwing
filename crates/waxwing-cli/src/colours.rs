//! Wallpaper, colours, and the looks that hold both.

use crate::talk::{ask, items, on_a_screen, say, say_json, tell, text, topic, Done};
use crate::values::add_hash;
use serde_json::{json, Value};
use std::path::{Path, PathBuf};

/// waxwingd runs in another folder, so it needs the whole path.
fn full_path(path: &Path) -> Result<String, String> {
    let full = std::path::absolute(path).map_err(|e| format!("Couldn't work out where {} is: {e}", path.display()))?;
    Ok(full.to_string_lossy().to_string())
}

// --------------------------------------------------------------------- wallpaper

pub fn set_wallpaper(path: &Path, monitor: Option<&str>) -> Done {
    tell("wallpaper.set", json!({ "path": full_path(path)?, "monitor": monitor }))?;
    say("Wallpaper changed.");
    Ok(())
}

pub fn next_wallpaper() -> Done {
    tell("wallpaper.next", json!({}))?;
    say(format!("Wallpaper changed to {}.", text(&topic("wallpaper")?, "name")));
    Ok(())
}

pub fn list_wallpapers(as_json: bool) -> Done {
    let all = ask("wallpaper.list", json!({}))?;
    if as_json {
        say_json(&all);
        return Ok(());
    }
    if items(&all).is_empty() {
        say("No pictures found. Put some in ~/Pictures/Wallpapers, or change wallpaper.folders.");
    }
    let current = topic("wallpaper")?;
    for picture in items(&all) {
        let mark = if picture["path"] == current["path"] { "*" } else { " " };
        let by = picture["by"].as_str().map(|name| format!(", by {name}")).unwrap_or_default();
        say(format!("{mark} {}{by}\n    {}", text(picture, "name"), text(picture, "path")));
    }
    Ok(())
}

pub fn current_wallpaper(as_json: bool) -> Done {
    let current = topic("wallpaper")?;
    if as_json {
        say_json(&current);
    } else {
        say(text(&current, "path"));
    }
    Ok(())
}

// ----------------------------------------------------------------------- colours

/// Splits "#c8515f" into three numbers.
fn parts(hex: &str) -> Option<(u8, u8, u8)> {
    let digits = hex.strip_prefix('#').filter(|digits| digits.len() == 6)?;
    let number = u32::from_str_radix(digits, 16).ok()?;
    Some(((number >> 16) as u8, (number >> 8) as u8, number as u8))
}

/// The hex code, with a small coloured block in front when that makes sense.
fn sample(hex: &str) -> String {
    match parts(hex) {
        Some((red, green, blue)) if on_a_screen() => format!("\x1b[48;2;{red};{green};{blue}m    \x1b[0m {hex}"),
        _ => hex.to_string(),
    }
}

pub fn pick(as_json: bool) -> Done {
    if !as_json {
        eprintln!("Click anywhere on the screen.");
    }
    let colour = ask("colour.pick", json!({}))?;
    if as_json {
        say_json(&colour);
    } else {
        say(format!("{}  (copied)", sample(colour.as_str().unwrap_or(""))));
    }
    Ok(())
}

pub fn from(hex: &str) -> Done {
    let hex = add_hash(hex);
    if parts(&hex).is_none() {
        return Err(format!("{hex} isn't a colour I can read. Write it like c8515f."));
    }
    tell("colour.from", json!({ "hex": hex }))?;
    say(format!("Colours now come from {}. To go back to the wallpaper: waxwing set colour.source wallpaper", sample(&hex)));
    Ok(())
}

pub fn palettes(as_json: bool) -> Done {
    let all = ask("palettes", json!({}))?;
    if as_json {
        say_json(&all);
        return Ok(());
    }
    for palette in items(&all) {
        say(format!("{:<20} {}, by {}", text(palette, "id"), text(palette, "name"), text(palette, "by")));
    }
    say("\nTo use one, change these two settings:");
    say("  waxwing set colour.palette <name>\n  waxwing set colour.source palette");
    Ok(())
}

pub fn show(as_json: bool) -> Done {
    let palette = topic("palette")?;
    if as_json {
        say_json(&palette);
        return Ok(());
    }
    for (name, value) in palette.as_object().into_iter().flatten() {
        if let Some(value) = value.as_str() {
            say(format!("{name:<9} {}", sample(value)));
        } else {
            for (number, colour) in items(value).iter().enumerate() {
                say(format!("{:<9} {}", format!("{name} {number}"), sample(colour.as_str().unwrap_or(""))));
            }
        }
    }
    Ok(())
}

pub fn list_apps(as_json: bool) -> Done {
    let apps = ask("apps.list", json!({}))?;
    if as_json {
        say_json(&apps);
        return Ok(());
    }
    for app in items(&apps) {
        let state = match (app["on"] == true, app["connected"] == true, app["can_connect"] == true) {
            (false, _, _) => "off",
            (true, true, _) => "on",
            (true, false, true) => "not connected",
            (true, false, false) => "on",
        };
        say(format!("{:<12} {state:<14} {}", text(app, "id"), text(app, "note")));
    }
    Ok(())
}

pub fn connect_app(id: &str) -> Done {
    let note = ask("apps.connect", json!({ "id": id }))?;
    say(format!("Connected {id}. {}", note.as_str().unwrap_or("")));
    Ok(())
}

// ------------------------------------------------------------------------- looks

pub fn save_look(path: &Path) -> Done {
    let mut path = PathBuf::from(path);
    if path.extension().is_none() {
        path.set_extension("waxwing");
    }
    if path.exists() {
        return Err(format!("{} is already there. Pick another name.", path.display()));
    }
    tell("look.save", json!({ "path": full_path(&path)? }))?;
    say(format!("Saved your look in {}. The wallpaper is inside it too.", path.display()));
    Ok(())
}

/// Long lists don't help anyone, so cut them.
fn short(value: &Value) -> String {
    let text = value.to_string();
    if text.chars().count() > 40 { text.chars().take(37).collect::<String>() + "..." } else { text }
}

pub fn show_look(path: &Path, as_json: bool) -> Done {
    let look = ask("look.read", json!({ "path": full_path(path)? }))?;
    if as_json {
        say_json(&look);
        return Ok(());
    }
    say(format!("{} would change:", text(&look, "name")));
    for change in items(&look["changes"]) {
        say(format!("  {}: {} -> {}", text(change, "key"), short(&change["from"]), short(&change["to"])));
    }
    if let Some(name) = look["wallpaper"].as_str() {
        say(format!("  the wallpaper: {name}"));
    }
    say(format!("To use it: waxwing look apply \"{}\"", path.display()));
    Ok(())
}

pub fn apply_look(path: &Path) -> Done {
    tell("look.apply", json!({ "path": full_path(path)? }))?;
    say("Using the new look. To go back: waxwing look undo");
    Ok(())
}

pub fn list_looks(as_json: bool) -> Done {
    let looks = ask("look.ready", json!({}))?;
    if as_json {
        say_json(&looks);
        return Ok(());
    }
    for look in items(&looks) {
        say(format!("{:<12} {}", text(look, "id"), text(look, "about")));
    }
    Ok(())
}

pub fn undo_look() -> Done {
    tell("look.undo", json!({}))?;
    say("Your old look is back.");
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn hex_codes() {
        assert_eq!(parts("#c8515f"), Some((200, 81, 95)));
        assert_eq!(parts("c8515f"), None);
        assert_eq!(parts("#c851"), None);
        assert_eq!(parts("#red999"), None);
        assert_eq!(parts("#ééé"), None);
    }

    #[test]
    fn long_values_are_cut() {
        assert_eq!(short(&json!(34)), "34");
        assert_eq!(short(&json!("x".repeat(90))).chars().count(), 40);
    }
}
