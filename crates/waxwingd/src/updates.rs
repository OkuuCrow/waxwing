//! Looks for updates. It never installs anything. You do that yourself in a
//! terminal, where you can see what happens.

use crate::app::App;
use crate::util;
use serde_json::{json, Value};
use std::process::{Command, Stdio};
use std::sync::Arc;

/// One place updates come from.
struct Source {
    /// The program that has to be installed.
    program: &'static str,
    name: &'static str,
    check: &'static [&'static str],
    install: &'static str,
    read: fn(&str) -> Vec<String>,
}

/// The first system one that's installed gets used, plus Flatpak and firmware.
const SYSTEM: [Source; 7] = [
    Source { program: "apt", name: "Debian packages", check: &["apt", "list", "--upgradable"], install: "sudo apt update && sudo apt full-upgrade", read: read_apt },
    Source { program: "dnf", name: "Fedora packages", check: &["dnf", "-q", "check-update"], install: "sudo dnf upgrade", read: read_dnf },
    Source { program: "zypper", name: "openSUSE packages", check: &["zypper", "-q", "list-updates"], install: "if grep -q tumbleweed /etc/os-release; then sudo zypper dup; else sudo zypper update; fi", read: read_zypper },
    Source { program: "checkupdates", name: "Arch packages", check: &["checkupdates"], install: "sudo pacman -Syu", read: read_first_word },
    Source { program: "xbps-install", name: "Void packages", check: &["xbps-install", "-Mun"], install: "sudo xbps-install -Su", read: read_first_word },
    Source { program: "apk", name: "Alpine packages", check: &["apk", "list", "-u"], install: "doas apk upgrade -U", read: read_first_word },
    Source { program: "pacman", name: "Arch packages", check: &["pacman", "-Qu"], install: "sudo pacman -Syu", read: read_first_word },
];
const OTHERS: [Source; 2] = [
    Source { program: "flatpak", name: "Flatpak apps", check: &["flatpak", "remote-ls", "--updates", "--columns=name"], install: "flatpak update", read: read_lines },
    Source { program: "fwupdmgr", name: "Firmware", check: &["fwupdmgr", "get-updates", "--json"], install: "fwupdmgr update", read: read_firmware },
];

/// "vim/noble-updates 2:9.1 amd64 [upgradable from: 2:9.0]"
fn read_apt(text: &str) -> Vec<String> {
    text.lines().filter_map(|line| line.split_once('/')).map(|(name, _)| name.to_string()).collect()
}

/// "vim-common.x86_64    2:9.1-1.fc43    updates"
fn read_dnf(text: &str) -> Vec<String> {
    text.lines()
        .take_while(|line| !line.starts_with("Obsoleting"))
        .filter(|line| line.split_whitespace().count() == 3 && !line.starts_with(' '))
        .filter_map(|line| line.split_whitespace().next()?.rsplit_once('.'))
        .map(|(name, _)| name.to_string())
        .collect()
}

/// "v  | Main Repository | vim | 9.1.0 | 9.1.1 | x86_64"
fn read_zypper(text: &str) -> Vec<String> {
    text.lines().filter(|line| line.starts_with("v ")).filter_map(|line| line.split('|').nth(2)).map(|name| name.trim().to_string()).collect()
}

fn read_first_word(text: &str) -> Vec<String> {
    text.lines().filter_map(|line| line.split_whitespace().next()).map(String::from).collect()
}

fn read_lines(text: &str) -> Vec<String> {
    text.lines().map(str::trim).filter(|line| !line.is_empty()).map(String::from).collect()
}

fn read_firmware(text: &str) -> Vec<String> {
    let answer: Value = serde_json::from_str(text).unwrap_or_default();
    answer["Devices"].as_array().cloned().unwrap_or_default().iter().filter_map(|d| d["Name"].as_str().map(String::from)).collect()
}

fn look(source: &Source) -> Value {
    // Some of these end with an error code when there are updates, so only
    // the text counts.
    let output = Command::new(source.check[0]).args(&source.check[1..]).env("LC_ALL", "C").stdin(Stdio::null()).stderr(Stdio::null()).output();
    let text = output.map(|output| String::from_utf8_lossy(&output.stdout).to_string()).unwrap_or_default();
    json!({ "from": source.name, "names": (source.read)(&text), "install": source.install })
}

/// Checks everything. This can take a minute.
pub fn check(app: &App) -> Value {
    let system = SYSTEM.iter().find(|source| util::has_program(source.program));
    let others = OTHERS.iter().filter(|source| util::has_program(source.program));
    let lists: Vec<Value> = system.into_iter().chain(others).map(look).filter(|list| list["names"].as_array().is_some_and(|names| !names.is_empty())).collect();
    let count: usize = lists.iter().filter_map(|list| list["names"].as_array().map(|names| names.len())).sum();
    let answer = json!({ "count": count, "lists": lists, "checked": util::now(), "checking": false });
    app.hub.publish("updates", answer.clone());
    answer
}

/// Checks without making anyone wait.
pub fn check_later(app: &Arc<App>) {
    let mut now = app.hub.get("updates");
    if now["checking"] == true {
        return;
    }
    if now.is_null() {
        now = json!({ "count": 0, "lists": [], "checked": 0 });
    }
    now["checking"] = json!(true);
    app.hub.publish("updates", now);
    let app = app.clone();
    std::thread::spawn(move || check(&app));
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn reads_every_list() {
        assert_eq!(read_apt("Listing...\nvim/noble-updates,noble-security 2:9.1 amd64 [upgradable from: 2:9.0]\n"), ["vim"]);
        assert_eq!(read_dnf("\nvim-common.x86_64   2:9.1-1.fc43   updates\nObsoleting Packages\nold.noarch 1 updates\n"), ["vim-common"]);
        let zypper = "S  | Repository | Name | Current | Available | Arch\n---+---+---\nv  | Main Repository (OSS) | vim | 9.1.0 | 9.1.1 | x86_64\n";
        assert_eq!(read_zypper(zypper), ["vim"]);
        assert_eq!(read_first_word("linux 6.18.1-1 -> 6.18.2-1\n"), ["linux"]);
        assert_eq!(read_lines("Firefox\n\n Krita \n"), ["Firefox", "Krita"]);
        assert_eq!(read_firmware("{\"Devices\":[{\"Name\":\"UEFI dbx\"}]}"), ["UEFI dbx"]);
        assert!(read_firmware("No updates").is_empty());
    }
}
