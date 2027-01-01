//! Icon themes for apps and files. Quickshell reads the theme only once, when
//! it starts. So we look the icons up ourselves, and a new theme shows at once.

use crate::store::{folders, title, MARK};
use serde_json::{json, Map, Value};
use std::fs;
use std::io::Read;
use std::path::{Component, Path, PathBuf};

/// Big enough for the launcher, and it still looks good when it's smaller.
const SIZE: i64 = 48;
const PICTURES: [&str; 3] = ["svg", "png", "xpm"];

/// What index.theme says: which folders there are, and which themes to try next.
struct Theme {
    place: PathBuf,
    /// The best folder for our size is first.
    folders: Vec<String>,
    inherits: Vec<String>,
}

pub fn is_theme(folder: &Path) -> bool {
    let text = fs::read_to_string(folder.join("index.theme")).unwrap_or_default();
    // Cursor themes have an index.theme too, but no folders with icons in it.
    text.lines().any(|line| line.strip_prefix("Directories").and_then(|rest| rest.trim_start().strip_prefix('=')).is_some_and(|list| !list.trim().is_empty()))
}

/// How badly a folder fits. 0 is perfect.
fn misfit(size: i64, kind: &str, min: i64, max: i64) -> i64 {
    if kind.eq_ignore_ascii_case("scalable") {
        // Made for other sizes, but it can stretch.
        return if (min..=max).contains(&SIZE) { 0 } else { 5 + (size - SIZE).abs() / 8 };
    }
    // Too big is better than too small, that looks blurry.
    if size >= SIZE { 1 + (size - SIZE) / 8 } else { 20 + (SIZE - size) * 2 }
}

fn read_theme(id: &str) -> Option<Theme> {
    let place = folders().into_iter().map(|folder| folder.join(id)).find(|place| place.join("index.theme").is_file())?;
    let text = fs::read_to_string(place.join("index.theme")).ok()?;
    let mut list: Vec<String> = Vec::new();
    let mut inherits = Vec::new();
    let mut found: Vec<(i64, String)> = Vec::new();
    // size, type, min, max, scale of the section we're in
    let mut now = (String::new(), 0, String::from("Threshold"), None, None, 1);
    let mut finish = |now: &(String, i64, String, Option<i64>, Option<i64>, i64)| {
        if now.1 > 0 {
            let (size, scale) = (now.1, now.5);
            found.push((misfit(size * scale, &now.2, now.3.unwrap_or(size), now.4.unwrap_or(size)), now.0.clone()));
        }
    };
    for line in text.lines().map(str::trim) {
        if let Some(name) = line.strip_prefix('[').and_then(|rest| rest.strip_suffix(']')) {
            finish(&now);
            now = (name.to_string(), 0, String::from("Threshold"), None, None, 1);
            continue;
        }
        let Some((key, value)) = line.split_once('=') else { continue };
        let value = value.trim();
        let names = || value.split(',').map(|name| name.trim().to_string()).filter(|name| !name.is_empty());
        match key.trim() {
            "Directories" | "ScaledDirectories" => list.extend(names()),
            "Inherits" => inherits.extend(names()),
            "Size" => now.1 = value.parse().unwrap_or(0),
            "Type" => now.2 = value.to_string(),
            "MinSize" => now.3 = value.parse().ok(),
            "MaxSize" => now.4 = value.parse().ok(),
            "Scale" => now.5 = value.parse().unwrap_or(1).clamp(1, 8),
            _ => {}
        }
    }
    finish(&now);
    found.retain(|(_, name)| list.contains(name));
    found.sort_by_key(|(bad, _)| *bad);
    Some(Theme { place, folders: found.into_iter().map(|(_, name)| name).collect(), inherits })
}

/// The theme and the ones it builds on. hicolor is left out, because
/// Quickshell finds those icons by itself.
fn family(id: &str) -> Vec<Theme> {
    let mut seen = vec!["hicolor".to_string()];
    let mut waiting = vec![id.to_string()];
    let mut list = Vec::new();
    while !waiting.is_empty() && list.len() < 8 {
        let next = waiting.remove(0);
        if seen.contains(&next) {
            continue;
        }
        if let Some(theme) = read_theme(&next) {
            waiting.extend(theme.inherits.clone());
            list.push(theme);
        }
        seen.push(next);
    }
    list
}

fn look_up(family: &[Theme], name: &str) -> Option<String> {
    // A name is never a path. This keeps "../../secret" out.
    if name.is_empty() || name.contains('/') {
        return None;
    }
    for theme in family {
        for folder in &theme.folders {
            for end in PICTURES {
                let file = theme.place.join(folder).join(format!("{name}.{end}"));
                if file.is_file() {
                    return Some(file.to_string_lossy().to_string());
                }
            }
        }
    }
    None
}

/// {name: path} for a list of icon names. Ones the theme doesn't have are "".
pub fn find(theme: &str, names: &[String]) -> Value {
    let family = if theme.is_empty() { Vec::new() } else { family(theme) };
    let mut found = Map::new();
    for name in names.iter().take(2000) {
        found.insert(name.clone(), json!(look_up(&family, name).unwrap_or_default()));
    }
    Value::Object(found)
}

/// The icons in the preview. The first name that exists gets used.
const SHOWN: [&[&str]; 6] = [
    &["folder", "inode-directory"],
    &["firefox", "web-browser", "internet-web-browser"],
    &["utilities-terminal", "org.gnome.Terminal", "terminal"],
    &["system-file-manager", "org.gnome.Nautilus", "user-home"],
    &["preferences-system", "systemsettings", "preferences-desktop"],
    &["text-x-generic", "accessories-text-editor", "text-plain"],
];

/// [{id, name, icons, mine}]
pub fn list() -> Value {
    let mut found: Vec<(String, Value)> = Vec::new();
    for folder in folders() {
        for entry in fs::read_dir(&folder).into_iter().flatten().flatten() {
            let id = entry.file_name().to_string_lossy().to_string();
            let place = entry.path();
            if id.starts_with('.') || ["default", "hicolor", "locolor"].contains(&id.as_str()) || found.iter().any(|(other, _)| *other == id) || !is_theme(&place) {
                continue;
            }
            let family = family(&id);
            let icons: Vec<String> = SHOWN.iter().filter_map(|names| names.iter().find_map(|name| look_up(&family, name))).collect();
            // Some are only parts of other themes, and have nothing to show.
            if icons.len() < 3 {
                continue;
            }
            found.push((id.clone(), json!({ "id": id, "name": title(&place).unwrap_or(id), "icons": icons, "mine": place.join(MARK).is_file() })));
        }
    }
    found.sort_by_key(|(id, _)| id.to_lowercase());
    Value::Array(found.into_iter().map(|(_, item)| item).collect())
}

// -------------------------------------------------------------------- taking icons out of a download

/// Looks at the start of a file. The name alone could be a lie.
fn is_picture(path: &Path) -> bool {
    let mut start = [0; 256];
    let size = fs::File::open(path).and_then(|mut file| file.read(&mut start)).unwrap_or(0);
    let start = &start[..size];
    match path.extension().and_then(|end| end.to_str()) {
        Some("png") => start.starts_with(b"\x89PNG"),
        Some("xpm") => start.starts_with(b"/* XPM"),
        Some("svg") => String::from_utf8_lossy(start).trim_start_matches('\u{feff}').trim_start().starts_with('<'),
        _ => false,
    }
}

/// Does a link stay inside the folder with all the themes? We count how deep
/// it goes: "../" is one up, and it can't go above the start.
fn stays_inside(link: &Path, mut depth: i32) -> bool {
    for part in link.components() {
        match part {
            Component::Normal(_) => depth += 1,
            Component::CurDir => {}
            Component::ParentDir => depth -= 1,
            _ => return false,
        }
        if depth < 0 {
            return false;
        }
    }
    true
}

/// Moves the icons of an unpacked theme to where they belong. Big themes have
/// 80,000 files, so moving is a lot faster than copying.
pub fn take(theme: &Path, root: &Path, target: &Path) -> Result<(), String> {
    take_folder(theme, root, target, 1)
}

fn take_folder(from: &Path, root: &Path, to: &Path, depth: i32) -> Result<(), String> {
    let failed = |e: std::io::Error| format!("Couldn't put the icons in place: {e}");
    fs::create_dir_all(to).map_err(failed)?;
    for entry in fs::read_dir(from).into_iter().flatten().flatten() {
        let (path, goal) = (entry.path(), to.join(entry.file_name()));
        let Ok(kind) = entry.file_type() else { continue };
        if kind.is_symlink() {
            // Themes are full of links, like "gedit" to "text-editor".
            let Ok(link) = fs::read_link(&path) else { continue };
            if !stays_inside(&link, depth) {
                continue;
            }
            // What it points at might have moved already, so if it's still
            // there it has to be inside too.
            if fs::canonicalize(&path).is_ok_and(|real| !real.starts_with(root)) {
                continue;
            }
            std::os::unix::fs::symlink(link, goal).map_err(failed)?;
        } else if kind.is_dir() && depth < 8 {
            take_folder(&path, root, &goal, depth + 1)?;
        } else if kind.is_file() && is_picture(&path) {
            use std::os::unix::fs::PermissionsExt;
            fs::set_permissions(&path, fs::Permissions::from_mode(0o644)).ok();
            fs::rename(&path, &goal).map_err(failed)?;
        }
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::os::unix::fs::symlink;

    #[test]
    fn picks_the_best_size() {
        // A stretchy picture, then bigger ones, then smaller ones.
        let bad = [misfit(64, "Scalable", 16, 256), misfit(48, "Fixed", 48, 48), misfit(64, "Threshold", 64, 64), misfit(32, "Threshold", 32, 32), misfit(16, "Fixed", 16, 16)];
        assert!(bad.is_sorted(), "{bad:?}");
    }

    #[test]
    fn links_cant_leave() {
        // From theme/48/apps, which is three folders deep.
        assert!(stays_inside(Path::new("../../scalable/apps/a.svg"), 3));
        assert!(stays_inside(Path::new("../../../Other/apps/a.svg"), 3));
        assert!(!stays_inside(Path::new("../../../../secret"), 3));
        assert!(!stays_inside(Path::new("/etc/passwd"), 3));
    }

    #[test]
    fn only_takes_pictures() {
        let base = std::env::temp_dir().join(format!("waxwing-icon-test-{}", std::process::id()));
        fs::remove_dir_all(&base).ok();
        let apps = base.join("in/Nice/48/apps");
        fs::create_dir_all(&apps).unwrap();
        fs::write(base.join("in/Nice/index.theme"), "[Icon Theme]\nName=Nice\nDirectories=48/apps\n[48/apps]\nSize=48\n").unwrap();
        fs::write(apps.join("good.svg"), "<svg/>").unwrap();
        fs::write(apps.join("fake.png"), "#!/bin/sh").unwrap();
        fs::write(apps.join("run.sh"), "echo no").unwrap();
        symlink("good.svg", apps.join("other.svg")).unwrap();
        symlink("/etc/passwd", apps.join("secret.svg")).unwrap();
        symlink("../../../../../etc/passwd", apps.join("secret2.svg")).unwrap();
        assert!(is_theme(&base.join("in/Nice")));
        let root = fs::canonicalize(base.join("in")).unwrap();
        take(&root.join("Nice"), &root, &base.join("out")).unwrap();
        let mut names: Vec<String> = fs::read_dir(base.join("out/48/apps")).unwrap().flatten().map(|entry| entry.file_name().to_string_lossy().to_string()).collect();
        names.sort();
        assert_eq!(names, ["good.svg", "other.svg"]);
        fs::remove_dir_all(&base).ok();
    }
}
