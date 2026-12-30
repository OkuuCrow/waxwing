//! Remembers what you copy.
//!
//! wl-paste (from the wl-clipboard package) runs "waxwing clipboard-store"
//! every time something is copied, and that sends it here.

use crate::util;
use serde_json::{json, Value};
use std::fs;
use std::path::PathBuf;

pub struct Clipboard {
    folder: PathBuf,
    pub items: Vec<Value>,
}

/// Longer text than this gets cut in the list. The whole thing is still saved.
const PREVIEW: usize = 300;
/// Don't remember anything bigger than 8 MB.
const BIGGEST: usize = 8 * 1024 * 1024;

impl Clipboard {
    pub fn new(folder: PathBuf) -> Clipboard {
        // Only you should be able to look in here.
        fs::create_dir_all(&folder).ok();
        use std::os::unix::fs::PermissionsExt;
        fs::set_permissions(&folder, fs::Permissions::from_mode(0o700)).ok();
        let text = fs::read_to_string(folder.join("index.json")).unwrap_or_default();
        Clipboard { folder, items: serde_json::from_str(&text).unwrap_or_default() }
    }

    /// Saves one copied thing. The data is already in a file.
    pub fn store(&mut self, kind: &str, data: &[u8], keep: usize) -> Result<(), String> {
        if data.is_empty() || data.len() > BIGGEST {
            return Ok(());
        }
        let text = String::from_utf8_lossy(data);
        if kind == "text" && text.trim().is_empty() {
            return Ok(());
        }
        let id = util::short_hash(data);
        let pinned = self.items.iter().any(|item| item["id"] == id && item["pinned"] == true);
        // Copying the same thing again just moves it to the top.
        self.items.retain(|item| item["id"] != id);
        util::write_atomic(&self.folder.join(&id), data)?;

        let mut item = json!({ "id": id, "kind": kind, "time": util::now(), "size": data.len(), "pinned": pinned });
        if kind == "image" {
            item["path"] = json!(self.folder.join(&id).to_string_lossy());
        } else {
            let short: String = text.trim().chars().take(PREVIEW).collect();
            item["what"] = json!(guess(&short));
            item["text"] = json!(short);
        }
        self.items.insert(0, item);
        self.tidy(keep, 0);
        self.save()
    }

    /// Throws away old ones, but never pinned ones.
    pub fn tidy(&mut self, keep: usize, days: u64) {
        let oldest = if days == 0 { 0 } else { util::now().saturating_sub(days * 86400) };
        let mut count = 0;
        let mut gone = Vec::new();
        self.items.retain(|item| {
            if item["pinned"] == true {
                return true;
            }
            count += 1;
            let stays = count <= keep && item["time"].as_u64().unwrap_or(0) >= oldest;
            if !stays {
                gone.push(item["id"].as_str().unwrap_or("").to_string());
            }
            stays
        });
        self.remove_files(&gone);
    }

    fn remove_files(&self, ids: &[String]) {
        for id in ids.iter().filter(|id| !id.is_empty()) {
            fs::remove_file(self.folder.join(id)).ok();
        }
    }

    pub fn save(&self) -> Result<(), String> {
        util::write_atomic(&self.folder.join("index.json"), Value::Array(self.items.clone()).to_string().as_bytes())
    }

    /// The file with the full data, to put it back on the clipboard.
    pub fn file(&self, id: &str) -> Option<(PathBuf, String)> {
        let item = self.items.iter().find(|item| item["id"] == id)?;
        Some((self.folder.join(id), item["kind"].as_str().unwrap_or("text").to_string()))
    }

    pub fn delete(&mut self, id: &str) -> Result<(), String> {
        self.items.retain(|item| item["id"] != id);
        // Ids are only letters and numbers, so this can't leave the folder.
        if id.chars().all(|c| c.is_ascii_hexdigit()) {
            self.remove_files(&[id.to_string()]);
        }
        self.save()
    }

    pub fn pin(&mut self, id: &str, pinned: bool) -> Result<(), String> {
        for item in &mut self.items {
            if item["id"] == id {
                item["pinned"] = json!(pinned);
            }
        }
        self.save()
    }

    /// Forgets everything that isn't pinned.
    pub fn clear(&mut self) -> Result<(), String> {
        self.tidy(0, 0);
        self.save()
    }
}

/// Works out what a piece of text is, so the list can show it better.
fn guess(text: &str) -> &'static str {
    let one_line = !text.contains('\n');
    if one_line && crate::palette::from_hex(text).is_some() {
        "colour"
    } else if one_line && !text.contains(' ') && (text.starts_with("https://") || text.starts_with("http://")) {
        "link"
    } else if text.starts_with("file://") || (one_line && text.starts_with('/') && PathBuf::from(text).exists()) {
        "file"
    } else {
        "text"
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn keeps_order_pins_and_limits() {
        let folder = std::env::temp_dir().join(format!("waxwing-clip-{}", std::process::id()));
        fs::remove_dir_all(&folder).ok();
        let mut clipboard = Clipboard::new(folder.clone());
        clipboard.store("text", b"one", 3).unwrap();
        let first = clipboard.items[0]["id"].as_str().unwrap().to_string();
        clipboard.pin(&first, true).unwrap();
        for text in ["two", "three", "four", "five", "three"] {
            clipboard.store("text", text.as_bytes(), 3).unwrap();
        }
        let texts: Vec<_> = clipboard.items.iter().map(|item| item["text"].as_str().unwrap().to_string()).collect();
        assert_eq!(texts, ["three", "five", "four", "one"]);
        clipboard.store("text", b"   \n", 3).unwrap();
        assert_eq!(clipboard.items.len(), 4);
        // Loading again gives the same list.
        assert_eq!(Clipboard::new(folder.clone()).items.len(), 4);
        clipboard.clear().unwrap();
        assert_eq!(clipboard.items.len(), 1);
        assert_eq!(fs::read_dir(&folder).unwrap().count(), 2, "only the index and the pinned one");
    }

    #[test]
    fn guessing() {
        assert_eq!(guess("#c8515f"), "colour");
        assert_eq!(guess("https://niri-wm.github.io"), "link");
        assert_eq!(guess("see https://a.b for more"), "text");
        assert_eq!(guess("/etc/passwd"), "file");
    }
}
