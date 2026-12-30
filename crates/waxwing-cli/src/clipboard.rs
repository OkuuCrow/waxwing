//! Clipboard history from the command line, and the part that saves new things.

use crate::process::runtime_folder;
use crate::talk::{items, say, say_json, tell, text, topic, Done};
use serde_json::{json, Value};
use std::fs::OpenOptions;
use std::io::{Read, Write};
use std::os::unix::fs::OpenOptionsExt;
use std::process::{Command, Stdio};

/// waxwingd doesn't keep anything bigger, so don't bother reading it.
const BIGGEST: u64 = 8 * 1024 * 1024;

/// What kind of thing was copied, from the list of types the app offers.
/// Gives back the kind and, for pictures, the type to ask for.
fn pick_kind(types: &str) -> Option<(&'static str, String)> {
    let types: Vec<&str> = types.lines().map(str::trim).collect();
    // Password managers add this so nobody saves the password.
    if types.contains(&"x-kde-passwordManagerHint") {
        return None;
    }
    let plain = ["UTF8_STRING", "STRING", "TEXT", "text/uri-list"];
    if types.iter().any(|kind| kind.starts_with("text/plain") || plain.contains(kind)) {
        return Some(("text", String::new()));
    }
    // Browsers also offer HTML for a copied picture, so look for pictures first.
    let picture = types.iter().find(|kind| **kind == "image/png").or(types.iter().find(|kind| kind.starts_with("image/")));
    if let Some(picture) = picture {
        return Some(("image", picture.to_string()));
    }
    types.iter().any(|kind| kind.starts_with("text/")).then(|| ("text", String::new()))
}

/// wl-paste runs this every time something is copied.
pub fn store() -> Done {
    let state = std::env::var("CLIPBOARD_STATE").unwrap_or_default();
    if ["sensitive", "clear", "nil"].contains(&state.as_str()) {
        return Ok(());
    }
    let types = crate::process::output_of("wl-paste", &["--list-types"]).unwrap_or_default();
    let Some((kind, picture)) = pick_kind(&types) else { return Ok(()) };

    let mut data = Vec::new();
    if kind == "image" {
        // Empty our input first. The other app can only send one copy at a
        // time, so asking for the picture before that would hang.
        std::io::copy(&mut std::io::stdin(), &mut std::io::sink()).ok();
        let mut paste = Command::new("wl-paste")
            .args(["--type", &picture])
            .stdin(Stdio::null())
            .stdout(Stdio::piped())
            .spawn()
            .map_err(|e| format!("Couldn't run wl-paste: {e}"))?;
        if let Some(output) = paste.stdout.take() {
            output.take(BIGGEST + 1).read_to_end(&mut data).map_err(|e| e.to_string())?;
        }
        paste.wait().ok();
    } else {
        std::io::stdin().take(BIGGEST + 1).read_to_end(&mut data).map_err(|e| e.to_string())?;
    }
    if data.is_empty() || data.len() as u64 > BIGGEST {
        return Ok(());
    }

    // Mode 0600 means only you can read it.
    let path = runtime_folder()?.join(format!("copied-{}", std::process::id()));
    let mut file = OpenOptions::new().write(true).create(true).truncate(true).mode(0o600).open(&path).map_err(|e| e.to_string())?;
    let result = file
        .write_all(&data)
        .map_err(|e| e.to_string())
        .and_then(|_| tell("clipboard.store", json!({ "kind": kind, "file": path.to_string_lossy() })));
    std::fs::remove_file(&path).ok();
    result
}

/// One line for the list, cut short so it fits.
fn one_line(item: &Value) -> String {
    if text(item, "kind") == "image" {
        return format!("[picture, {} KB]", item["size"].as_u64().unwrap_or(0) / 1024);
    }
    let words = text(item, "text").split_whitespace().collect::<Vec<_>>().join(" ");
    if words.chars().count() > 70 {
        return words.chars().take(67).collect::<String>() + "...";
    }
    words
}

pub fn list(as_json: bool) -> Done {
    let all = topic("clipboard")?;
    if as_json {
        say_json(&all);
        return Ok(());
    }
    if items(&all).is_empty() {
        say("Nothing copied yet.");
    }
    for (number, item) in items(&all).iter().enumerate() {
        let pin = if item["pinned"] == true { "*" } else { " " };
        say(format!("{:>3} {pin} {}", number + 1, one_line(item)));
    }
    Ok(())
}

/// Takes the number from the list, or the long id from --json.
pub fn copy(which: &str) -> Done {
    let mut id = which.to_string();
    // Ids have 16 letters, so anything short is a place in the list.
    if let (true, Ok(number)) = (which.len() < 5, which.parse::<usize>()) {
        let all = topic("clipboard")?;
        let item = number.checked_sub(1).and_then(|place| items(&all).get(place));
        let item = item.ok_or(format!("There's no number {number}. See the list with: waxwing clipboard list"))?;
        id = text(item, "id").to_string();
    }
    tell("clipboard.copy", json!({ "id": id }))?;
    say("Copied.");
    Ok(())
}

pub fn clear() -> Done {
    tell("clipboard.clear", json!({}))?;
    say("Forgot everything except what you pinned.");
    Ok(())
}

pub fn private(on: bool) -> Done {
    tell("clipboard.private", json!({ "on": on }))?;
    say(if on { "Not remembering what you copy. Turn it back with: waxwing clipboard private off" } else { "Remembering what you copy again." });
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn passwords_are_skipped() {
        assert_eq!(pick_kind("text/plain\nx-kde-passwordManagerHint\n"), None);
    }

    #[test]
    fn text_wins_over_pictures() {
        assert_eq!(pick_kind("image/png\ntext/plain;charset=utf-8").unwrap().0, "text");
        assert_eq!(pick_kind("UTF8_STRING").unwrap().0, "text");
    }

    #[test]
    fn copied_pictures() {
        assert_eq!(pick_kind("text/html\nimage/jpeg\nimage/png"), Some(("image", "image/png".to_string())));
        assert_eq!(pick_kind("image/webp"), Some(("image", "image/webp".to_string())));
        assert_eq!(pick_kind("text/html").unwrap().0, "text");
        assert_eq!(pick_kind("application/x-thing"), None);
        assert_eq!(pick_kind(""), None);
    }

    #[test]
    fn long_text_is_cut() {
        let line = one_line(&json!({ "kind": "text", "text": "word\n".repeat(50) }));
        assert_eq!(line.chars().count(), 70);
        assert_eq!(one_line(&json!({ "kind": "image", "size": 4096 })), "[picture, 4 KB]");
    }
}
