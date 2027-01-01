//! Gets cursor and icon themes from a file or from the KDE Store.
//!
//! Anybody can upload to the store, so we don't trust what's in a download.
//! It's unpacked in a private folder, and only real cursors or pictures get
//! taken out of it. Scripts never do, and nothing in it ever runs.

use crate::app::App;
use crate::{cursors, icons, util};
use serde_json::{json, Value};
use std::fs;
use std::path::{Path, PathBuf};
use std::process::Command;
use std::sync::atomic::{AtomicUsize, Ordering};

/// Nothing bigger than this gets downloaded, in bytes.
const BIGGEST: u64 = 250_000_000;
/// We put this file in every theme we install, so we know which are ours.
pub const MARK: &str = ".from-waxwing";
const WORK: &str = ".waxwing-work-";

#[derive(Clone, Copy, PartialEq)]
pub enum Kind {
    Cursors,
    Icons,
}

impl Kind {
    /// The number of its shelf in the store.
    fn shelf(self) -> u64 {
        match self {
            Kind::Cursors => 107,
            Kind::Icons => 132,
        }
    }
    fn setting(self) -> &'static str {
        match self {
            Kind::Cursors => "look.cursor_theme",
            Kind::Icons => "look.icon_theme",
        }
    }
    fn what(self) -> &'static str {
        match self {
            Kind::Cursors => "a cursor theme",
            Kind::Icons => "an icon theme",
        }
    }
    /// Goes after the name when the normal one is taken.
    fn ending(self) -> &'static str {
        match self {
            Kind::Cursors => "-cursors",
            Kind::Icons => "-icons",
        }
    }
    fn is_theme(self, folder: &Path) -> bool {
        match self {
            Kind::Cursors => cursors::is_theme(folder),
            Kind::Icons => icons::is_theme(folder),
        }
    }
}

/// Where new ones go.
pub fn my_folder() -> PathBuf {
    waxwing_proto::data_dir().parent().map(|folder| folder.join("icons")).unwrap_or_else(|| waxwing_proto::home().join(".local/share/icons"))
}

/// Every folder that can hold themes. Yours are first, because they win.
pub fn folders() -> Vec<PathBuf> {
    let mut list = vec![my_folder(), waxwing_proto::home().join(".icons")];
    let system = std::env::var("XDG_DATA_DIRS").ok().filter(|dirs| !dirs.is_empty()).unwrap_or("/usr/local/share:/usr/share".into());
    list.extend(system.split(':').map(|folder| Path::new(folder).join("icons")));
    list
}

/// The name from index.theme.
pub fn title(theme: &Path) -> Option<String> {
    let text = fs::read_to_string(theme.join("index.theme")).ok()?;
    text.lines().find_map(|line| line.strip_prefix("Name=")).map(|name| name.trim().to_string()).filter(|name| !name.is_empty())
}

/// Deletes one that came from here.
pub fn remove(app: &App, kind: Kind, id: &str) -> Result<(), String> {
    let theme = my_folder().join(clean_name(id).filter(|name| name == id).ok_or("That's not a name of a theme.")?);
    if !theme.join(MARK).is_file() || !kind.is_theme(&theme) {
        return Err("Waxwing didn't put that one there, so it won't delete it either.".into());
    }
    if app.settings.lock().unwrap().text(kind.setting()) == id {
        app.reset_setting(kind.setting())?;
    }
    fs::remove_dir_all(&theme).map_err(|e| format!("Couldn't delete it: {e}"))
}

// -------------------------------------------------------------------- unpacking

/// A folder name without anything strange in it.
fn clean_name(name: &str) -> Option<String> {
    let clean: String = name.chars().filter(|c| c.is_alphanumeric() || " ._-+()".contains(*c)).take(80).collect();
    let clean = clean.trim_matches([' ', '.']).to_string();
    (!clean.is_empty() && clean != "default" && clean != "hicolor").then_some(clean)
}

const PACKED: [&str; 9] = [".tar.gz", ".tgz", ".tar.xz", ".txz", ".tar.bz2", ".tbz2", ".tar.zst", ".tar", ".zip"];

/// "Bibata-Modern-Ice.tar.xz" is "Bibata-Modern-Ice".
fn without_ending(file: &str) -> Option<&str> {
    // to_ascii_lowercase keeps the length, so the cut lands in the right place.
    let small = file.to_ascii_lowercase();
    PACKED.iter().find(|end| small.ends_with(*end)).map(|end| &file[..file.len() - end.len()])
}

/// A new empty folder that only you can read. It's next to where the theme
/// goes, so files can be moved there instead of copied.
fn work_folder(parent: &Path) -> Result<PathBuf, String> {
    use std::os::unix::fs::DirBuilderExt;
    static COUNT: AtomicUsize = AtomicUsize::new(0);
    let folder = parent.join(format!("{WORK}{}-{}", std::process::id(), COUNT.fetch_add(1, Ordering::Relaxed)));
    fs::create_dir_all(parent).ok();
    fs::remove_dir_all(&folder).ok();
    fs::DirBuilder::new().mode(0o700).create(&folder).map_err(|e| format!("Couldn't make a folder to work in: {e}"))?;
    Ok(folder)
}

fn unpack(file: &Path, folder: &Path) -> Result<(), String> {
    let is_zip = file.to_string_lossy().to_ascii_lowercase().ends_with(".zip");
    if is_zip && !util::has_program("unzip") {
        return Err("This is a .zip file. Install unzip and try again.".into());
    }
    // No single file may get bigger than about 200 MB. That stops a small
    // download from filling the whole disk.
    let script = if is_zip { "ulimit -f 409600; exec unzip -qq -o \"$1\" -d \"$2\"" } else { "ulimit -f 409600; exec tar -xf \"$1\" -C \"$2\" --no-same-owner --no-same-permissions" };
    let output = Command::new("sh").args(["-c", script, "sh"]).arg(file).arg(folder).output().map_err(|e| e.to_string())?;
    if output.status.success() { Ok(()) } else { Err("That file couldn't be opened. Is it a .tar.gz, .tar.xz or .zip?".into()) }
}

/// Finds the themes in an unpacked download.
fn find_themes(kind: Kind, folder: &Path, depth: u32, found: &mut Vec<PathBuf>) {
    if kind.is_theme(folder) {
        found.push(folder.to_path_buf());
        return;
    }
    if depth == 0 {
        return;
    }
    for entry in fs::read_dir(folder).into_iter().flatten().flatten() {
        // Not through links, those could lead anywhere.
        if entry.file_type().is_ok_and(|kind| kind.is_dir()) {
            find_themes(kind, &entry.path(), depth - 1, found);
        }
    }
}

/// Takes what we want out of one theme, with its name and who made it.
fn take_theme(kind: Kind, theme: &Path, root: &Path, target: &Path, name: &str) -> Result<(), String> {
    let root = fs::canonicalize(root).map_err(|e| e.to_string())?;
    match kind {
        Kind::Cursors => cursors::take(theme, &root, target)?,
        Kind::Icons => icons::take(theme, &root, target)?,
    }
    // Only small normal files.
    for name in ["index.theme", "LICENSE", "COPYING", "AUTHORS"] {
        let from = theme.join(name);
        if fs::symlink_metadata(&from).is_ok_and(|info| info.is_file() && info.len() < 400_000) {
            fs::copy(&from, target.join(name)).ok();
        }
    }
    if !target.join("index.theme").is_file() {
        fs::write(target.join("index.theme"), format!("[Icon Theme]\nName={name}\n")).ok();
    }
    Ok(())
}

/// Deletes work folders that stayed behind, if the computer went off halfway.
pub fn clean_up() {
    for entry in fs::read_dir(my_folder()).into_iter().flatten().flatten() {
        let name = entry.file_name().to_string_lossy().to_string();
        if name.starts_with(WORK) && entry.file_type().is_ok_and(|kind| kind.is_dir()) {
            fs::remove_dir_all(entry.path()).ok();
        }
    }
}

/// Installs every theme in a file. Answers with their names.
fn install_into(kind: Kind, file: &Path, called: &str, home: &Path, source: &str) -> Result<Vec<String>, String> {
    let folder = work_folder(home)?;
    let result = (|| {
        unpack(file, &folder)?;
        let mut themes = Vec::new();
        find_themes(kind, &folder, 4, &mut themes);
        if themes.is_empty() {
            return Err(match kind {
                Kind::Cursors => "There are no Linux cursors in that file. Some downloads are only for Windows.",
                Kind::Icons => "There's no icon theme in that file.",
            }
            .to_string());
        }
        themes.sort();
        let mut names = Vec::new();
        for theme in themes.iter().take(40) {
            let own = if *theme == folder { None } else { theme.file_name().and_then(|name| clean_name(&name.to_string_lossy())) };
            let mut name = own.or_else(|| clean_name(called)).ok_or("That theme has no name.")?;
            // Don't touch a theme you put there yourself. And cursors can have
            // the same name as icons, so don't mix those up either.
            let old = home.join(&name);
            if old.exists() && !(old.join(MARK).is_file() && kind.is_theme(&old)) {
                name += kind.ending();
            }
            // Make it next to the old one first, so there's never half a theme.
            let fresh = home.join(format!(".{name}.new"));
            fs::remove_dir_all(&fresh).ok();
            let copied = take_theme(kind, theme, &folder, &fresh, &name).and_then(|_| fs::write(fresh.join(MARK), format!("{source}\n")).map_err(|e| e.to_string()));
            let moved = copied.and_then(|_| {
                fs::remove_dir_all(home.join(&name)).ok();
                fs::rename(&fresh, home.join(&name)).map_err(|e| format!("Couldn't put it in place: {e}"))
            });
            if let Err(problem) = moved {
                fs::remove_dir_all(&fresh).ok();
                return Err(problem);
            }
            names.push(name);
        }
        Ok(names)
    })();
    fs::remove_dir_all(&folder).ok();
    result
}

/// Installs a file from your computer, and starts using it.
pub fn import(app: &App, kind: Kind, path: &str) -> Result<Value, String> {
    let path = util::expand(path.trim().trim_start_matches("file://"));
    if !path.is_file() {
        return Err(format!("There's no file at {}.", path.display()));
    }
    let name = path.file_name().unwrap_or_default().to_string_lossy().to_string();
    let called = without_ending(&name).ok_or("That has to be a .tar.gz, .tar.xz or .zip file.")?;
    finish(app, kind, install_into(kind, &path, called, &my_folder(), &name)?)
}

fn finish(app: &App, kind: Kind, names: Vec<String>) -> Result<Value, String> {
    if let Some(first) = names.first() {
        app.change_setting(kind.setting(), &json!(first))?;
        // The same theme again? Then the setting didn't change, but the files did.
        app.hub.event("icons_changed", Value::Null);
    }
    Ok(json!({ "names": names }))
}

// -------------------------------------------------------------------- the KDE Store

/// Tests can point this at a pretend store.
fn store() -> String {
    std::env::var("WAXWING_TEST_STORE").unwrap_or("https://api.kde-look.org".into())
}

/// Only these belong to the store.
fn is_store_address(address: &str) -> bool {
    if std::env::var("WAXWING_TEST_STORE").is_ok_and(|test| address.starts_with(&format!("{test}/"))) {
        return true;
    }
    let Some(rest) = address.strip_prefix("https://") else { return false };
    let host = rest.split(['/', '?', '#']).next().unwrap_or("");
    ["pling.com", "opendesktop.org", "kde-look.org", "kde.org"].iter().any(|ours| host == *ours || host.ends_with(&format!(".{ours}")))
}

/// Downloads with curl. Without a target it gives back what it read.
fn download(address: &str, target: Option<&Path>, biggest: u64) -> Result<Vec<u8>, String> {
    let mut curl = Command::new("curl");
    curl.args(["-fsSL", "--max-redirs", "4", "--proto", "=http,https", "--proto-redir", "=https", "--connect-timeout", "15", "--max-time", "900", "--speed-time", "40", "--speed-limit", "500", "--max-filesize", &biggest.to_string()]);
    if let Some(target) = target {
        curl.arg("-o").arg(target);
    }
    let output = curl.args(["--", address]).output().map_err(|_| "The KDE Store needs curl. Install it and try again.")?;
    match output.status.code() {
        Some(0) => Ok(output.stdout),
        Some(63) => Err("That's too big to be a theme.".into()),
        _ => Err("Couldn't reach the KDE Store. Are you online?".into()),
    }
}

fn ask_store(path: &str) -> Result<Vec<Value>, String> {
    let answer = download(&format!("{}/ocs/v1/{path}", store()), None, 8_000_000)?;
    let answer: Value = serde_json::from_slice(&answer).map_err(|_| "The KDE Store sent something I can't read.")?;
    match answer["data"].as_array() {
        Some(list) => Ok(list.clone()),
        None => Err(format!("The KDE Store said no. {}", answer["message"].as_str().unwrap_or(""))),
    }
}

/// The store writes some numbers as text.
fn number(value: &Value) -> u64 {
    value.as_u64().or_else(|| value.as_str()?.parse().ok()).unwrap_or(0)
}

/// Files that could work here: [(number in the list, name, KB)]. For cursors,
/// Windows versions and the drawings they're made from don't.
fn usable_files(kind: Kind, item: &Value) -> Vec<(usize, String, u64)> {
    (1..=40)
        .filter_map(|i| {
            let name = item[format!("downloadname{i}")].as_str()?;
            let small = name.to_ascii_lowercase();
            without_ending(name)?;
            let wrong = kind == Kind::Cursors && ["windows", "bitmap", "hyprcursor", "source", "-src", "svg"].iter().any(|word| small.contains(word));
            (!wrong).then(|| (i, name.to_string(), number(&item[format!("downloadsize{i}")])))
        })
        .collect()
}

/// What the shell needs to know about one thing in the store.
fn describe(kind: Kind, item: &Value) -> Value {
    let text = |name: &str| item[name].as_str().unwrap_or("").replace("&amp;", "&").replace("&#39;", "'").replace("&quot;", "\"");
    let files: Vec<Value> = usable_files(kind, item).into_iter().map(|(number, name, size)| json!({ "number": number, "name": name, "size": size })).collect();
    let id = number(&item["id"]);
    let picture = [text("smallpreviewpic1"), text("previewpic1")].into_iter().find(|address| is_store_address(address)).unwrap_or_default();
    json!({
        "id": id,
        "name": text("name"),
        "by": text("personid"),
        "downloads": number(&item["downloads"]),
        "score": number(&item["score"]),
        "picture": picture,
        "page": format!("https://store.kde.org/p/{id}"),
        "files": files,
    })
}

/// "https://store.kde.org/p/1197198" or only "1197198".
fn number_in_link(text: &str) -> Option<u64> {
    let text = text.trim();
    if let Ok(id) = text.parse() {
        return (id > 99_999).then_some(id);
    }
    if !text.contains("://") {
        return None;
    }
    let after = text.split("/p/").nth(1)?;
    after.split(|c: char| !c.is_ascii_digit()).next()?.parse().ok()
}

fn one_item(kind: Kind, id: u64) -> Result<Value, String> {
    let item = ask_store(&format!("content/data/{id}?format=json"))?.into_iter().next().ok_or("The KDE Store doesn't have that one.")?;
    if number(&item["typeid"]) != kind.shelf() {
        return Err(format!("That's in the store, but it isn't {}.", kind.what()));
    }
    Ok(item)
}

/// Looks on one shelf of the store. sort is "popular", "new" or "best".
pub fn search(kind: Kind, text: &str, sort: &str, page: u64) -> Result<Value, String> {
    if let Some(id) = number_in_link(text) {
        return Ok(json!([describe(kind, &one_item(kind, id)?)]));
    }
    let safe: String = text.trim().bytes().map(|b| if b.is_ascii_alphanumeric() { (b as char).to_string() } else { format!("%{b:02X}") }).collect();
    let order = match sort {
        "new" => "new",
        "best" => "high",
        _ => "down",
    };
    let found = ask_store(&format!("content/data?categories={}&search={safe}&sortmode={order}&page={page}&format=json", kind.shelf()))?;
    Ok(Value::Array(found.iter().map(|item| describe(kind, item)).collect()))
}

/// Downloads the small picture of a theme, once. Answers with the file.
pub fn picture(address: &str) -> Result<Value, String> {
    if !is_store_address(address) {
        return Err("That picture isn't from the store.".into());
    }
    let target = waxwing_proto::cache_dir().join("store").join(util::short_hash(address.as_bytes()));
    if !target.is_file() {
        let data = download(address, None, 6_000_000)?;
        util::write_atomic(&target, &data)?;
    }
    Ok(json!(target.to_string_lossy()))
}

/// Downloads a theme from the store, installs it and starts using it.
/// file is its number in the list. Without one it takes the first that works.
pub fn install(app: &App, kind: Kind, id: u64, file: Option<u64>) -> Result<Value, String> {
    // Download links stop working after a while, so get a fresh one.
    let item = one_item(kind, id)?;
    let files = usable_files(kind, &item);
    let (place, name, _) = files
        .iter()
        .find(|(place, ..)| file.is_none_or(|file| *place as u64 == file))
        .ok_or("None of its files work on Linux. Have a look at its page in the store.")?;
    let link = item[format!("downloadlink{place}")].as_str().unwrap_or("");
    if !is_store_address(link) {
        return Err("This one is kept on another website. Download it from its page, and then open the file here.".into());
    }
    let folder = work_folder(&my_folder())?;
    let target = folder.join(clean_name(name).unwrap_or("theme.tar.gz".into()));
    let result = download(link, Some(&target), BIGGEST).and_then(|_| {
        check_sum(&target, item[format!("downloadmd5sum{place}")].as_str().unwrap_or(""))?;
        install_into(kind, &target, without_ending(name).unwrap_or(name), &my_folder(), &format!("https://store.kde.org/p/{id}"))
    });
    fs::remove_dir_all(&folder).ok();
    finish(app, kind, result?)
}

/// Did the whole file arrive?
fn check_sum(file: &Path, wanted: &str) -> Result<(), String> {
    let path = file.to_string_lossy();
    match util::output_of("md5sum", &["--", &path]) {
        Some(answer) if wanted.len() == 32 && !answer.trim_start_matches('\\').starts_with(&wanted.to_lowercase()) => Err("The download didn't arrive in one piece. Try again.".into()),
        _ => Ok(()),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::cursors::tests::cursor;

    #[test]
    fn only_copies_real_cursors() {
        let base = std::env::temp_dir().join(format!("waxwing-cursor-test-{}", std::process::id()));
        fs::remove_dir_all(&base).ok();
        let (theme, home) = (base.join("in/Pack/Nice One"), base.join("home"));
        fs::create_dir_all(theme.join("cursors")).unwrap();
        fs::create_dir_all(&home).unwrap();
        fs::write(theme.join("cursors/left_ptr"), cursor(&[24])).unwrap();
        fs::write(theme.join("cursors/evil"), "#!/bin/sh\nrm -rf ~").unwrap();
        fs::write(theme.join("install.sh"), "echo no").unwrap();
        std::os::unix::fs::symlink("left_ptr", theme.join("cursors/arrow")).unwrap();
        std::os::unix::fs::symlink("/etc/passwd", theme.join("cursors/secret")).unwrap();
        let file = base.join("pack.tar.gz");
        assert!(Command::new("tar").arg("-czf").arg(&file).arg("-C").arg(base.join("in")).arg(".").status().unwrap().success());

        assert_eq!(install_into(Kind::Cursors, &file, "pack", &home, "test").unwrap(), ["Nice One"]);
        let mut names: Vec<String> = fs::read_dir(home.join("Nice One/cursors")).unwrap().flatten().map(|entry| entry.file_name().to_string_lossy().to_string()).collect();
        names.sort();
        assert_eq!(names, ["arrow", "left_ptr"]);
        assert!(!home.join("Nice One/install.sh").exists());
        // Again is fine, and one that you made yourself isn't touched.
        assert_eq!(install_into(Kind::Cursors, &file, "pack", &home, "test").unwrap(), ["Nice One"]);
        fs::remove_file(home.join("Nice One").join(MARK)).unwrap();
        assert_eq!(install_into(Kind::Cursors, &file, "pack", &home, "test").unwrap(), ["Nice One-cursors"]);
        fs::write(&file, "nothing").unwrap();
        assert!(install_into(Kind::Cursors, &file, "pack", &home, "test").is_err());
        fs::remove_dir_all(&base).ok();
    }

    #[test]
    fn picks_the_right_files() {
        // This is what the store really says about one of them.
        let item = json!({ "id": 1197198, "name": "Bibata Modern Ice", "typeid": 107, "downloads": "480363", "downloadname1": "Bibata-Cursor", "downloadname2": "Bibata-Modern-Ice-Windows.zip", "downloadname3": "Bibata-Modern-Ice.tar.xz", "downloadsize3": 1662 });
        assert_eq!(usable_files(Kind::Cursors, &item), [(3, "Bibata-Modern-Ice.tar.xz".to_string(), 1662)]);
        assert_eq!(describe(Kind::Cursors, &item)["downloads"], 480363);
    }

    #[test]
    fn knows_addresses() {
        assert!(is_store_address("https://files06.pling.com/api/files/download/j/abc"));
        assert!(!is_store_address("http://files06.pling.com/a") && !is_store_address("https://pling.com.evil.org/a") && !is_store_address("https://notpling.com/a"));
        assert_eq!(number_in_link("https://store.kde.org/p/1197198/"), Some(1197198));
        assert_eq!(number_in_link("https://www.gnome-look.org/p/1197198"), Some(1197198));
        assert_eq!(number_in_link("bibata"), None);
        assert_eq!(clean_name("../../etc"), Some("etc".into()));
        assert_eq!((clean_name(".."), clean_name("default")), (None, None));
        assert_eq!(without_ending("A.B.tar.gz"), Some("A.B"));
    }
}
