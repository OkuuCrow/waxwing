//! Puts everything of yours in one file, and gets it back out again.
//! It uses tar, so you can open a backup without Waxwing too.

use crate::app::App;
use crate::util;
use std::fs;
use std::path::{Path, PathBuf};
use std::process::Command;
use std::sync::atomic::{AtomicUsize, Ordering};

/// What goes in: the name inside the backup, and where it lives.
type Parts = Vec<(&'static str, PathBuf)>;

fn parts() -> Parts {
    vec![
        ("settings", waxwing_proto::config_dir()),
        ("data", waxwing_proto::data_dir()),
        ("calendars", waxwing_proto::data_dir().parent().unwrap_or(Path::new("/")).join("calendars")),
    ]
}

/// These get made again by themselves.
fn is_ours(name: &str) -> bool {
    name == "generated" || name.starts_with('.') || name.ends_with(".tmp")
}

/// Copies a folder. Only real files and folders. A link in a backup could
/// point anywhere, so those are left out.
fn copy(from: &Path, to: &Path) -> Result<u32, String> {
    let mut count = 0;
    for entry in fs::read_dir(from).into_iter().flatten().flatten() {
        let name = entry.file_name().to_string_lossy().to_string();
        let Ok(kind) = entry.file_type() else { continue };
        if is_ours(&name) {
            continue;
        }
        let target = to.join(&name);
        if kind.is_dir() {
            count += copy(&entry.path(), &target)?;
        } else if kind.is_file() {
            fs::create_dir_all(to).map_err(|e| e.to_string())?;
            fs::copy(entry.path(), &target).map_err(|e| format!("Couldn't copy {name}: {e}"))?;
            count += 1;
        }
    }
    Ok(count)
}

/// A new empty folder that only you can read.
fn work_folder() -> Result<PathBuf, String> {
    use std::os::unix::fs::DirBuilderExt;
    // Restoring also saves a backup, so two can be busy in the same second.
    static COUNT: AtomicUsize = AtomicUsize::new(0);
    let number = COUNT.fetch_add(1, Ordering::Relaxed);
    let folder = waxwing_proto::cache_dir().join(format!("backup-{}-{number}", std::process::id()));
    fs::create_dir_all(waxwing_proto::cache_dir()).ok();
    fs::remove_dir_all(&folder).ok();
    fs::DirBuilder::new().mode(0o700).create(&folder).map_err(|e| format!("Couldn't make a folder to work in: {e}"))?;
    Ok(folder)
}

fn tar(args: &[&str], folder: &Path, file: &Path) -> Result<(), String> {
    let output = Command::new("tar").args(args).arg("-f").arg(file).arg("-C").arg(folder).args(if args.contains(&"-c") { &["."][..] } else { &[] }).output().map_err(|_| "This needs tar. Install it and try again.")?;
    if output.status.success() {
        return Ok(());
    }
    Err(format!("That didn't work: {}", String::from_utf8_lossy(&output.stderr).lines().next().unwrap_or("tar didn't say why")))
}

/// Saves everything. Answers with how many files went in.
pub fn save(path: &str) -> Result<u32, String> {
    save_parts(&parts(), &util::expand(path))
}

fn save_parts(parts: &Parts, path: &Path) -> Result<u32, String> {
    let folder = work_folder()?;
    let result = (|| {
        let mut count = 0;
        for (name, place) in parts {
            count += copy(place, &folder.join(name))?;
        }
        fs::write(folder.join("waxwing-backup"), format!("{}\n", env!("CARGO_PKG_VERSION"))).map_err(|e| e.to_string())?;
        if let Some(parent) = path.parent() {
            fs::create_dir_all(parent).map_err(|e| format!("Couldn't make {}: {e}", parent.display()))?;
        }
        // Your notes are private, so make the file yours only before it's filled.
        use std::os::unix::fs::OpenOptionsExt;
        fs::OpenOptions::new().write(true).create(true).truncate(true).mode(0o600).open(path).map_err(|e| format!("Couldn't write {}: {e}", path.display()))?;
        tar(&["-c", "-z"], &folder, path)?;
        Ok(count)
    })();
    fs::remove_dir_all(&folder).ok();
    result
}

/// Puts a backup back. What you have now is saved first, so you can go back.
pub fn restore(app: &App, path: &str) -> Result<(u32, String), String> {
    let path = util::expand(path);
    if !path.is_file() {
        return Err(format!("There's no file at {}.", path.display()));
    }
    let before = waxwing_proto::state_dir().join("before-restore.tar.gz");
    let result = restore_parts(&parts(), &path, &before).map(|count| (count, before.to_string_lossy().to_string()));
    if result.is_ok() {
        app.reload_settings();
        crate::todo::publish(app);
        app.hub.event("calendar_changed", serde_json::Value::Null);
    }
    result
}

fn restore_parts(parts: &Parts, path: &Path, before: &Path) -> Result<u32, String> {
    let folder = work_folder()?;
    let result = (|| {
        let opened = tar(&["-x", "-z", "--no-same-owner", "--no-same-permissions"], &folder, path);
        if opened.is_err() || !folder.join("waxwing-backup").is_file() {
            return Err("That file isn't a Waxwing backup.".into());
        }
        save_parts(parts, before)?;
        let mut count = 0;
        for (name, place) in parts {
            count += copy(&folder.join(name), place)?;
        }
        Ok(count)
    })();
    fs::remove_dir_all(&folder).ok();
    result
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn saves_and_puts_back() {
        let base = std::env::temp_dir().join(format!("waxwing-restore-test-{}", std::process::id()));
        let mine = base.join("mine");
        fs::create_dir_all(&mine).unwrap();
        fs::write(mine.join("notes.md"), "old").unwrap();
        let parts: Parts = vec![("data", mine.clone())];
        let (file, before) = (base.join("a.tar.gz"), base.join("before.tar.gz"));
        assert_eq!(save_parts(&parts, &file).unwrap(), 1);
        fs::write(mine.join("notes.md"), "new").unwrap();
        assert_eq!(restore_parts(&parts, &file, &before).unwrap(), 1);
        assert_eq!(fs::read_to_string(mine.join("notes.md")).unwrap(), "old");
        // And what was there before can come back too.
        restore_parts(&parts, &before, &base.join("again.tar.gz")).unwrap();
        assert_eq!(fs::read_to_string(mine.join("notes.md")).unwrap(), "new");
        assert!(restore_parts(&parts, &mine.join("notes.md"), &before).is_err());
        fs::remove_dir_all(base).ok();
    }

    #[test]
    fn copies_files_but_not_links() {
        let base = std::env::temp_dir().join(format!("waxwing-backup-test-{}", std::process::id()));
        let (from, to) = (base.join("from"), base.join("to"));
        fs::create_dir_all(from.join("niri/generated")).unwrap();
        fs::write(from.join("waxwing.toml"), "a").unwrap();
        fs::write(from.join("niri/user.kdl"), "b").unwrap();
        fs::write(from.join("niri/generated/base.kdl"), "c").unwrap();
        std::os::unix::fs::symlink("/etc/passwd", from.join("link")).unwrap();
        assert_eq!(copy(&from, &to).unwrap(), 2);
        assert!(to.join("niri/user.kdl").is_file() && !to.join("niri/generated").exists() && !to.join("link").exists());
        fs::remove_dir_all(base).ok();
    }
}
