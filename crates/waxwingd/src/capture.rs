//! Records the screen, and reads text and QR codes from it.

use crate::app::App;
use crate::util;
use chrono::Local;
use serde_json::{json, Value};
use std::fs;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::sync::Arc;

pub struct Recording {
    pid: u32,
}

/// Lets you drag a box on the screen. Answers like "10,20 300x200".
fn pick_area() -> Result<String, String> {
    if !util::has_program("slurp") {
        return Err("Picking an area needs slurp. Install it and try again.".into());
    }
    util::output_of("slurp", &[]).map(|text| text.trim().to_string()).filter(|text| !text.is_empty()).ok_or("Nothing was picked.".into())
}

/// Takes a picture of an area into a temporary file.
fn picture_of_area(zoom: &str) -> Result<PathBuf, String> {
    if !util::has_program("grim") {
        return Err("This needs grim. Install it and try again.".into());
    }
    let area = pick_area()?;
    let file = waxwing_proto::runtime_dir().join("area.png");
    util::output_of("grim", &["-s", zoom, "-g", &area, &file.to_string_lossy()]).ok_or("Couldn't take a picture of that area.")?;
    Ok(file)
}

/// Copies the text you can see in an area.
pub fn read_text(app: &App) -> Result<String, String> {
    if !util::has_program("tesseract") {
        return Err("Reading text needs tesseract. Install it and try again.".into());
    }
    let languages = app.settings.lock().unwrap().text("capture.languages");
    // Bigger letters are easier to read.
    let file = picture_of_area("3")?;
    let text = util::output_of("tesseract", &[&file.to_string_lossy(), "-", "-l", &languages]);
    fs::remove_file(&file).ok();
    let text = text.ok_or(format!("tesseract couldn't read it. Do you have its files for \"{languages}\"?"))?;
    let text = text.trim().to_string();
    if text.is_empty() { Err("There's no text there that I can read.".into()) } else { Ok(text) }
}

/// Reads a QR code in an area, or in a picture you give it.
pub fn read_code(picture: Option<&Path>) -> Result<String, String> {
    if !util::has_program("zbarimg") {
        return Err("Reading codes needs zbar. Install it and try again.".into());
    }
    let (file, temporary) = match picture {
        Some(file) => (file.to_path_buf(), false),
        None => (picture_of_area("2")?, true),
    };
    let text = util::output_of("zbarimg", &["-q", "--raw", &file.to_string_lossy()]);
    if temporary {
        fs::remove_file(&file).ok();
    }
    text.map(|text| text.trim().to_string()).filter(|text| !text.is_empty()).ok_or("There's no code there that I can read.".into())
}

/// Starts recording. `what` is "area" or "screen".
pub fn start(app: &Arc<App>, what: &str, sound: bool, gif: bool) -> Result<(), String> {
    if app.recording.lock().unwrap().is_some() {
        return Err("It's already recording.".into());
    }
    if !util::has_program("wf-recorder") {
        return Err("Recording needs wf-recorder. Install it and try again.".into());
    }
    if gif && !util::has_program("ffmpeg") {
        return Err("Making a GIF needs ffmpeg. Install it and try again.".into());
    }
    let mut args: Vec<String> = Vec::new();
    if what == "area" {
        args.extend(["-g".into(), pick_area()?]);
    } else {
        let world = app.world.lock().unwrap();
        let screen = world.workspaces.iter().find(|w| w["is_focused"] == true).and_then(|w| w["output"].as_str());
        args.extend(["-o".into(), screen.ok_or("niri didn't say which screen you're on.")?.to_string()]);
    }
    let folder = util::expand(&app.settings.lock().unwrap().text("capture.folder"));
    fs::create_dir_all(&folder).map_err(|e| format!("Couldn't make {}: {e}", folder.display()))?;
    let file = folder.join(format!("Recording from {}.mp4", Local::now().format("%Y-%m-%d %H-%M-%S")));
    // Without -D it waits for something to move before it can stop, and the
    // end of a still picture gets cut off.
    args.push("-D".into());
    args.extend(["-x".into(), "yuv420p".into(), "-f".into(), file.to_string_lossy().to_string()]);
    if sound && !gif {
        args.push("-a".into());
    }
    let mut child = Command::new("wf-recorder")
        .args(&args)
        .stdin(Stdio::null())
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .spawn()
        .map_err(|e| format!("Couldn't start recording: {e}"))?;
    *app.recording.lock().unwrap() = Some(Recording { pid: child.id() });
    app.hub.publish("recording", json!({ "since": util::now(), "gif": gif }));

    // Wait for it to finish, whoever stops it.
    let app = app.clone();
    std::thread::spawn(move || {
        child.wait().ok();
        app.recording.lock().unwrap().take();
        app.hub.publish("recording", Value::Null);
        match finish(&file, gif) {
            Ok(file) => app.hub.event("recorded", json!({ "path": file.to_string_lossy() })),
            Err(problem) => app.hub.event("error", json!({ "text": problem })),
        }
    });
    Ok(())
}

fn finish(file: &Path, gif: bool) -> Result<PathBuf, String> {
    let empty = fs::metadata(file).map(|info| info.len() < 100).unwrap_or(true);
    if empty {
        fs::remove_file(file).ok();
        return Err("The recording didn't work. Your ffmpeg might not be able to make H.264 video.".into());
    }
    if !gif {
        return Ok(file.to_path_buf());
    }
    let small = file.with_extension("gif");
    // GIFs only have 256 colours, so first find the best ones.
    let filter = "fps=15,scale='min(960,iw)':-1:flags=lanczos,split[a][b];[a]palettegen[p];[b][p]paletteuse";
    util::output_of("ffmpeg", &["-y", "-loglevel", "error", "-i", &file.to_string_lossy(), "-vf", filter, &small.to_string_lossy()])
        .ok_or("The video is saved, but it couldn't be turned into a GIF.")?;
    fs::remove_file(file).ok();
    Ok(small)
}

pub fn stop(app: &App) -> Result<(), String> {
    let recording = app.recording.lock().unwrap();
    let recording = recording.as_ref().ok_or("It isn't recording.")?;
    // This is Ctrl+C, which lets it finish the file properly.
    util::output_of("kill", &["-INT", &recording.pid.to_string()]).map(|_| ()).ok_or("Couldn't stop the recording.".into())
}

/// Remembers the last colours you picked.
pub fn remember_colour(app: &App, hex: &str) {
    let mut list = picked_colours();
    list.retain(|old| old != hex);
    list.insert(0, hex.to_string());
    list.truncate(12);
    util::write_atomic(&waxwing_proto::state_dir().join("picked-colours.json"), json!(list).to_string().as_bytes()).ok();
    app.hub.publish("picked", json!(list));
}

pub fn picked_colours() -> Vec<String> {
    let text = fs::read_to_string(waxwing_proto::state_dir().join("picked-colours.json")).unwrap_or_default();
    serde_json::from_str(&text).unwrap_or_default()
}
