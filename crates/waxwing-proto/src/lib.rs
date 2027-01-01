//! The small bits that the daemon and the command line tool both need:
//! where the socket is, and how to send one question and read one answer.
//!
//! Every message is one line of JSON.

use serde_json::{json, Value};
use std::io::{BufRead, BufReader, Write};
use std::os::unix::net::UnixStream;
use std::path::PathBuf;
use std::time::Duration;

/// Goes up if the messages ever change in a way that breaks old clients.
pub const PROTOCOL: u32 = 1;

/// Folder for sockets and lock files. Goes away when you log out.
pub fn runtime_dir() -> PathBuf {
    let base = std::env::var("XDG_RUNTIME_DIR").unwrap_or_else(|_| "/tmp".to_string());
    PathBuf::from(base).join("waxwing")
}

pub fn socket_path() -> PathBuf {
    runtime_dir().join("waxwingd.sock")
}

pub fn home() -> PathBuf {
    PathBuf::from(std::env::var("HOME").unwrap_or_else(|_| "/".to_string()))
}

/// Reads an XDG folder variable, or uses the normal folder in your home.
fn xdg(variable: &str, fallback: &str) -> PathBuf {
    match std::env::var(variable) {
        Ok(path) if path.starts_with('/') => PathBuf::from(path),
        _ => home().join(fallback),
    }
}

/// ~/.config/waxwing
pub fn config_dir() -> PathBuf {
    xdg("XDG_CONFIG_HOME", ".config").join("waxwing")
}

/// ~/.config
pub fn user_config_dir() -> PathBuf {
    xdg("XDG_CONFIG_HOME", ".config")
}

/// ~/.local/share/waxwing
pub fn data_dir() -> PathBuf {
    xdg("XDG_DATA_HOME", ".local/share").join("waxwing")
}

/// ~/.local/state/waxwing
pub fn state_dir() -> PathBuf {
    xdg("XDG_STATE_HOME", ".local/state").join("waxwing")
}

/// ~/.cache/waxwing
pub fn cache_dir() -> PathBuf {
    xdg("XDG_CACHE_HOME", ".cache").join("waxwing")
}

/// Where the installed files are (shell, templates, wallpapers).
/// WAXWING_SHARE lets you run it straight from the source folder.
pub fn share_dir() -> PathBuf {
    if let Ok(path) = std::env::var("WAXWING_SHARE") {
        return PathBuf::from(path);
    }
    for path in ["/usr/share/waxwing", "/usr/local/share/waxwing"] {
        if PathBuf::from(path).exists() {
            return PathBuf::from(path);
        }
    }
    PathBuf::from("/usr/share/waxwing")
}

/// Asks the daemon one thing and waits for the answer.
pub fn ask(cmd: &str, args: Value) -> Result<Value, String> {
    let stream = UnixStream::connect(socket_path())
        .map_err(|_| "Waxwing isn't running. Start it with: waxwing start".to_string())?;
    // Some answers take a while (making thumbnails), so wait up to 30 seconds.
    // Downloads get longer.
    let wait = if cmd.ends_with(".install") || cmd.ends_with(".import") { 1000 } else { 30 };
    stream.set_read_timeout(Some(Duration::from_secs(wait))).ok();

    let mut writer = stream.try_clone().map_err(|e| e.to_string())?;
    let request = json!({ "id": 1, "cmd": cmd, "args": args });
    writeln!(writer, "{request}").map_err(|e| e.to_string())?;

    let mut reader = BufReader::new(stream);
    let mut line = String::new();
    loop {
        line.clear();
        let size = reader.read_line(&mut line).map_err(|e| e.to_string())?;
        if size == 0 {
            return Err("Waxwing closed the connection before answering.".to_string());
        }
        let answer: Value = serde_json::from_str(&line).map_err(|e| e.to_string())?;
        // Skip anything that isn't the answer to our question.
        if answer["id"] != 1 {
            continue;
        }
        if answer["ok"] == true {
            return Ok(answer["data"].clone());
        }
        return Err(answer["error"].as_str().unwrap_or("Something went wrong.").to_string());
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn socket_is_inside_the_runtime_folder() {
        assert!(socket_path().starts_with(runtime_dir()));
    }
}
