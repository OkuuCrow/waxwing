//! Finds wallpapers and makes small previews. The shell draws the wallpaper
//! itself, but awww, swww or swaybg can do it too if you choose that.

use crate::util;
use serde_json::{json, Value};
use std::fs;
use std::path::{Path, PathBuf};
use std::process::{Child, Command, Stdio};
use std::sync::Mutex;

#[derive(Default)]
pub struct Wallpaper {
    swaybg: Option<Child>,
    daemon_started: bool,
}

const TYPES: [&str; 4] = ["jpg", "jpeg", "png", "webp"];

fn is_picture(path: &Path) -> bool {
    let end = path.extension().map(|end| end.to_string_lossy().to_lowercase()).unwrap_or_default();
    TYPES.contains(&end.as_str())
}

/// Every picture in the user's folders, then the ones that come with Waxwing.
pub fn list(folders: &[String]) -> Vec<Value> {
    let mut found: Vec<Value> = Vec::new();
    let mut add_folder = |folder: PathBuf, credits: &[Value]| {
        let mut files: Vec<PathBuf> = fs::read_dir(&folder)
            .map(|all| all.flatten().map(|e| e.path()).filter(|p| p.is_file() && is_picture(p)).collect())
            .unwrap_or_default();
        files.sort();
        for file in files.into_iter().take(500) {
            let path = file.to_string_lossy().to_string();
            if found.iter().any(|other| other["path"] == path) {
                continue;
            }
            let name = file.file_name().unwrap_or_default().to_string_lossy().to_string();
            let credit = credits.iter().find(|credit| credit["file"] == name);
            let title = credit.and_then(|c| c["title"].as_str()).map(String::from);
            found.push(json!({
                "path": path,
                "name": title.unwrap_or_else(|| file.file_stem().unwrap_or_default().to_string_lossy().to_string()),
                "by": credit.map(|c| c["by"].clone()),
                "licence": credit.map(|c| c["licence"].clone()),
            }));
        }
    };
    for folder in folders {
        add_folder(util::expand(folder), &[]);
    }
    let ours = waxwing_proto::share_dir().join("data/wallpapers");
    let credits = fs::read_to_string(ours.join("credits.json")).unwrap_or_default();
    add_folder(ours, &serde_json::from_str::<Vec<Value>>(&credits).unwrap_or_default());
    found
}

pub fn default_picture() -> String {
    waxwing_proto::share_dir().join("data/wallpapers/autumn-path.jpg").to_string_lossy().to_string()
}

/// Makes a small copy of a picture, or finds the one from last time.
pub fn preview(path: &str) -> Result<String, String> {
    let file = PathBuf::from(path);
    let changed = fs::metadata(&file)
        .and_then(|info| info.modified())
        .ok()
        .and_then(|time| time.duration_since(std::time::UNIX_EPOCH).ok())
        .map(|time| time.as_secs())
        .unwrap_or(0);
    // The name has the date in it, so an edited picture gets a new preview.
    let name = util::short_hash(format!("{path}{changed}").as_bytes());
    let folder = waxwing_proto::cache_dir().join("previews");
    let small = folder.join(format!("{name}.jpg"));
    // One at a time, or two could write the same file.
    static BUSY: Mutex<()> = Mutex::new(());
    let _wait = BUSY.lock().unwrap_or_else(|broken| broken.into_inner());
    if small.exists() {
        return Ok(small.to_string_lossy().to_string());
    }
    fs::create_dir_all(&folder).map_err(|e| e.to_string())?;
    let picture = util::small_picture(&file, 480, 300)?;
    let temp = folder.join(format!("{name}.part.jpg"));
    picture.save(&temp).map_err(|e| e.to_string())?;
    fs::rename(&temp, &small).map_err(|e| e.to_string())?;
    Ok(small.to_string_lossy().to_string())
}

/// Which program puts pictures on the screen here.
pub fn program() -> Option<&'static str> {
    ["awww", "swww", "swaybg"].into_iter().find(|name| util::has_program(name))
}

impl Wallpaper {
    /// Shows a picture. "monitors" is a table like {"DP-1": "/other.jpg"}.
    pub fn show(&mut self, path: &str, fill: &str, monitors: &Value, animate: bool, ours: bool) -> Result<(), String> {
        // Our own shell draws it, so the other programs can stop.
        if ours {
            self.stop();
            return Ok(());
        }
        let Some(program) = program() else {
            return Err("No wallpaper program found. Install awww or swaybg.".into());
        };
        let monitors: Vec<(String, String)> = monitors
            .as_object()
            .map(|map| map.iter().filter_map(|(name, file)| Some((name.clone(), file.as_str()?.to_string()))).collect())
            .unwrap_or_default();

        if program == "swaybg" {
            // swaybg shows one picture until it's closed. Start the new one
            // first and close the old one after, so there's no flash.
            let mode = if fill == "center" || fill == "tile" || fill == "fit" || fill == "stretch" { fill } else { "fill" };
            let mut command = Command::new("swaybg");
            command.args(["-o", "*", "-m", mode, "-i", path]);
            for (name, file) in &monitors {
                command.args(["-o", name, "-m", mode, "-i", file]);
            }
            let new = command.stdin(Stdio::null()).stdout(Stdio::null()).stderr(Stdio::null()).spawn().map_err(|e| e.to_string())?;
            if let Some(mut old) = self.swaybg.replace(new) {
                std::thread::spawn(move || {
                    std::thread::sleep(std::time::Duration::from_millis(400));
                    old.kill().ok();
                    old.wait().ok();
                });
            }
            return Ok(());
        }

        // awww and swww keep a program running in the background.
        if !self.daemon_started {
            util::start(&format!("{program}-daemon"), &[]);
            self.daemon_started = true;
            std::thread::sleep(std::time::Duration::from_millis(300));
        }
        let resize = match fill {
            "fit" => "fit",
            "center" => "no",
            _ => "crop",
        };
        let change = if animate { "fade" } else { "none" };
        let common = ["--resize", resize, "--transition-type", change, "--transition-duration", "0.4"];
        let mut args = vec!["img", path];
        args.extend(common);
        util::start(program, &args);
        for (name, file) in &monitors {
            let mut args = vec!["img", "-o", name, file];
            args.extend(common);
            util::start(program, &args);
        }
        Ok(())
    }

    pub fn stop(&mut self) {
        if let Some(mut old) = self.swaybg.take() {
            old.kill().ok();
            old.wait().ok();
        }
        if std::mem::take(&mut self.daemon_started) {
            util::start(program().unwrap_or("awww"), &["kill"]);
        }
    }
}
