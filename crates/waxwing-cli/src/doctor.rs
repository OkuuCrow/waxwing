//! "waxwing doctor" looks for anything that would make Waxwing work badly,
//! and shows the command that fixes it.

use crate::distro::{self, Distro};
use crate::process::{anyone_runs, first_program, has_program, output_of};
use crate::report;
use crate::session::pam_file;
use crate::talk::{ask, items, on_a_screen, say, say_json, topics, Done};
use serde_json::{json, Value};
use std::fs;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};

#[derive(Clone, Copy, PartialEq, Debug)]
enum State {
    Pass,
    Warning,
    Fail,
}

struct Check {
    name: &'static str,
    state: State,
    text: String,
    fix: Option<String>,
}

fn pass(name: &'static str, text: impl Into<String>) -> Check {
    Check { name, state: State::Pass, text: text.into(), fix: None }
}

fn warning(name: &'static str, text: impl Into<String>, fix: String) -> Check {
    Check { name, state: State::Warning, text: text.into(), fix: Some(fix) }
}

fn fail(name: &'static str, text: impl Into<String>, fix: String) -> Check {
    Check { name, state: State::Fail, text: text.into(), fix: Some(fix) }
}

type Version = (u32, u32);

/// Finds the first thing that looks like a version, so "niri 26.12 (v26.12)"
/// gives (26, 12).
fn find_version(text: &str) -> Option<Version> {
    text.split_whitespace().find_map(|word| {
        let mut numbers = word.trim_start_matches(['v', '(']).split('.');
        let major = numbers.next()?.parse().ok()?;
        // The second part can have letters behind it, like 3-beta.
        let minor: String = numbers.next()?.chars().take_while(|letter| letter.is_ascii_digit()).collect();
        Some((major, minor.parse().ok()?))
    })
}

// ------------------------------------------------------------ niri and Quickshell

fn judge_niri(version: Option<Version>, distro: &Distro) -> Check {
    match version {
        None => fail("niri", "niri isn't installed, or it doesn't say its version.", distro.install("niri")),
        Some((major, minor)) => {
            let name = format!("version {major}.{minor:02}");
            if (major, minor) >= (26, 12) {
                pass("niri", name)
            } else if (major, minor) >= (26, 4) {
                warning("niri", format!("{name} works, but tapping Super for the overview needs 26.12."), distro.install("niri"))
            } else {
                fail("niri", format!("{name} is too old. Waxwing needs 26.04 or newer."), distro.install("niri"))
            }
        }
    }
}

fn check_niri(distro: &Distro) -> Check {
    judge_niri(output_of("niri", &["--version"]).and_then(|text| find_version(&text)), distro)
}

fn check_quickshell(distro: &Distro) -> Check {
    let Some(program) = first_program(&["quickshell", "qs"]) else {
        return fail("Quickshell", "Quickshell isn't installed. The bar and panels need it.", distro.install("quickshell"));
    };
    match output_of(program, &["--version"]).and_then(|text| find_version(&text)) {
        Some((major, minor)) if (major, minor) >= (0, 3) => pass("Quickshell", format!("version {major}.{minor}")),
        Some((major, minor)) => {
            warning("Quickshell", format!("version {major}.{minor} is older than 0.3, so some panels may not open."), distro.install("quickshell"))
        }
        // This happens after a Qt update, until Quickshell is built again.
        None => fail("Quickshell", "Quickshell is installed but doesn't start. It may need an update to match your Qt.", distro.install("quickshell")),
    }
}

// ------------------------------------------------------------------------ portals

/// The folders where programs put shared files.
fn data_folders() -> Vec<PathBuf> {
    let list = std::env::var("XDG_DATA_DIRS").unwrap_or_default();
    let mut folders: Vec<PathBuf> = list.split(':').filter(|folder| !folder.is_empty()).map(PathBuf::from).collect();
    folders.extend(["/usr/local/share", "/usr/share", "/run/current-system/sw/share"].map(PathBuf::from));
    folders
}

fn in_data_folders(file: &str) -> bool {
    data_folders().iter().any(|folder| folder.join(file).is_file())
}

/// The first portal config that gets used on niri.
fn portal_config() -> String {
    let mut folders = vec![waxwing_proto::user_config_dir(), PathBuf::from("/etc/xdg"), PathBuf::from("/etc")];
    folders.extend(data_folders());
    for folder in folders {
        for name in ["niri-portals.conf", "portals.conf"] {
            if let Ok(text) = fs::read_to_string(folder.join("xdg-desktop-portal").join(name)) {
                return text;
            }
        }
    }
    String::new()
}

/// True when the file picker was set to something other than GNOME's.
fn has_other_file_picker(config: &str) -> bool {
    let setting = config.lines().find_map(|line| line.trim().strip_prefix("org.freedesktop.impl.portal.FileChooser")?.trim_start().strip_prefix('='));
    // The first name in the list is tried first.
    setting.and_then(|value| value.split(';').next()).is_some_and(|first| !["", "gnome", "*"].contains(&first.trim()))
}

fn check_portals(distro: &Distro) -> Vec<Check> {
    let mut checks = Vec::new();
    let portal = |name: &str| in_data_folders(&format!("xdg-desktop-portal/portals/{name}.portal"));
    checks.push(if portal("gtk") {
        pass("Portal (gtk)", "installed")
    } else {
        fail("Portal (gtk)", "Flatpak apps can't show notifications or read your settings without it.", distro.install("portal-gtk"))
    });
    checks.push(if portal("gnome") {
        pass("Portal (gnome)", "installed")
    } else {
        fail("Portal (gnome)", "Sharing your screen doesn't work without it.", distro.install("portal-gnome"))
    });
    checks.push(if has_other_file_picker(&portal_config()) {
        pass("File picker", "set in your portal config")
    } else if has_program("nautilus") {
        pass("File picker", "uses Nautilus")
    } else {
        warning("File picker", "Open and Save windows may not show up in some apps, because they use Nautilus on niri.", distro.install("nautilus"))
    });
    checks
}

// ------------------------------------------------------------------ system services

fn check_pam(distro: &Distro) -> Check {
    match pam_file() {
        Some("/etc/pam.d/login") => pass("Unlocking", "uses the normal login rules (/etc/pam.d/login)"),
        Some(path) => pass("Unlocking", format!("uses {path}")),
        None => fail("Unlocking", "There's no PAM file, so Waxwing won't lock. You couldn't get back in.", distro.make_pam_file()),
    }
}

fn check_xwayland(distro: &Distro) -> Check {
    if !has_program("xwayland-satellite") {
        return warning("X11 apps", "Older apps and many games need xwayland-satellite.", distro.install("xwayland-satellite"));
    }
    // niri asks it the same thing. Only 0.7 and newer say yes.
    let answer = Command::new("xwayland-satellite")
        .args([":0", "--test-listenfd-support"])
        .env_remove("DISPLAY")
        .stdin(Stdio::null())
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .status();
    if answer.is_ok_and(|status| status.success()) {
        pass("X11 apps", "xwayland-satellite is new enough")
    } else {
        warning("X11 apps", "xwayland-satellite is too old. niri needs 0.7 or newer.", distro.install("xwayland-satellite"))
    }
}

fn check_sound(distro: &Distro) -> Check {
    if !has_program("pipewire") || !has_program("wireplumber") {
        return fail("Sound", "Sound and screen sharing need PipeWire and WirePlumber.", distro.install("pipewire"));
    }
    if anyone_runs("pipewire") && anyone_runs("wireplumber") {
        return pass("Sound", "PipeWire is running");
    }
    let fix = if Path::new("/run/systemd/system").exists() {
        "systemctl --user enable --now pipewire pipewire-pulse wireplumber"
    } else {
        "log out and in again. If that doesn't help, start pipewire and wireplumber when you log in"
    };
    fail("Sound", "PipeWire or WirePlumber isn't running.", fix.to_string())
}

/// These start by themselves when a program asks for them.
fn starts_on_demand(name: &str) -> bool {
    in_data_folders(&format!("dbus-1/system-services/{name}.service"))
}

fn check_services(distro: &Distro) -> Vec<Check> {
    let mut checks = Vec::new();
    checks.push(if starts_on_demand("org.freedesktop.PolicyKit1") || anyone_runs("polkitd") {
        pass("Polkit", "installed")
    } else {
        fail("Polkit", "Apps can't ask for your password when they need to change the system.", distro.install("polkit"))
    });
    checks.push(if anyone_runs("NetworkManager") {
        pass("Network", "NetworkManager is running")
    } else if has_program("nmcli") {
        warning(
            "Network",
            "NetworkManager isn't running, so there's no Wi-Fi list. If something else runs your network, leave it like this.",
            distro.enable("NetworkManager"),
        )
    } else {
        warning("Network", "The Wi-Fi list needs NetworkManager. If something else runs your network, leave it like this.", distro.install("NetworkManager"))
    });
    checks.push(if starts_on_demand("org.freedesktop.UPower") || anyone_runs("upowerd") {
        pass("Battery", "UPower is installed")
    } else {
        warning("Battery", "Battery levels need UPower.", distro.install("upower"))
    });
    checks
}

// ------------------------------------------------------------------ small programs

fn check_programs(distro: &Distro) -> Vec<Check> {
    let mut checks = Vec::new();
    // The shell draws the wallpaper itself, unless you chose another program.
    let ours = ask("get", json!({ "key": "wallpaper.program" })).map_or(true, |program| program != "other");
    checks.push(match first_program(&["awww", "swww", "swaybg"]) {
        _ if ours => pass("Wallpaper", "shown by Waxwing"),
        Some(name) => pass("Wallpaper", format!("shown by {name}")),
        None => fail("Wallpaper", "Nothing here can show a wallpaper.", distro.install("wallpaper")),
    });
    checks.push(if has_program("wl-copy") && has_program("wl-paste") {
        pass("Clipboard", "wl-clipboard is installed")
    } else {
        fail("Clipboard", "Clipboard history needs wl-clipboard.", distro.install("wl-clipboard"))
    });
    checks.push(if has_program("qt6ct") {
        pass("Qt colours", "qt6ct is installed")
    } else {
        warning("Qt colours", "Qt apps won't follow your wallpaper without qt6ct.", distro.install("qt6ct"))
    });
    checks.push(if has_program("cava") {
        pass("Dancing bars", "cava is installed")
    } else {
        // Nobody needs these, so it isn't a warning.
        pass("Dancing bars", "cava isn't installed, so the music bars stay off")
    });
    checks.push(if has_program("gammastep") {
        pass("Night light", "gammastep is installed")
    } else {
        warning("Night light", "Night light needs gammastep.", distro.install("gammastep"))
    });
    checks.push(check_ddcutil(distro));
    checks
}

/// Extras you only miss when you use them. So these are never warnings.
fn check_extras(distro: &Distro) -> Vec<Check> {
    let extras: [(&str, &[&str], &[&str], &str); 6] = [
        ("Recording", &["slurp", "wf-recorder"], &["slurp", "wf-recorder"], "records the screen"),
        ("GIFs", &["ffmpeg"], &["ffmpeg"], "records an area as a GIF"),
        ("Copy text", &["slurp", "grim", "tesseract"], &["slurp", "grim", "tesseract"], "copies text from pictures"),
        ("QR codes", &["slurp", "grim", "zbarimg"], &["slurp", "grim", "zbar"], "reads QR codes"),
        ("USB sticks", &["udisksctl"], &["udisks2"], "opens and ejects drives"),
        ("Phone", &["kdeconnect-cli"], &["kdeconnect"], "connects your phone"),
    ];
    let mut checks = Vec::new();
    // Any one of these is enough.
    let keyboard = "Screen keyboard";
    checks.push(if first_program(&["wvkbd-mobintl", "wvkbd-deskintl", "wvkbd", "squeekboard"]).is_some() {
        pass(keyboard, "ready")
    } else {
        Check { fix: Some(distro.install("wvkbd")), ..pass(keyboard, "not installed. It lets you type without a keyboard") }
    });
    for (name, programs, packages, about) in extras {
        let missing: Vec<&str> = programs.iter().zip(packages).filter(|(program, _)| !has_program(program)).map(|(_, package)| *package).collect();
        if missing.is_empty() {
            checks.push(pass(name, "ready"));
        } else {
            let mut check = pass(name, format!("not installed. It {about}"));
            check.fix = Some(missing.iter().map(|package| distro.install(package)).collect::<Vec<_>>().join("\n"));
            checks.push(check);
        }
    }
    checks
}

fn check_ddcutil(distro: &Distro) -> Check {
    let name = "Monitor brightness";
    if !has_program("ddcutil") {
        // Lots of people never need this, so it isn't a warning.
        let mut check = pass(name, "not set up. You only need it to change the brightness of separate monitors");
        check.fix = Some(distro.install("ddcutil"));
        return check;
    }
    let buses: Vec<PathBuf> = files_in("/dev").into_iter().filter(|path| file_name(path).starts_with("i2c-")).collect();
    if buses.is_empty() {
        return warning(name, "ddcutil is installed, but the i2c-dev module isn't loaded.", "sudo modprobe i2c-dev && echo i2c-dev | sudo tee /etc/modules-load.d/i2c-dev.conf".to_string());
    }
    if buses.iter().any(|bus| can_write(bus)) {
        return pass(name, "ddcutil is ready");
    }
    warning(name, "ddcutil is installed, but you aren't allowed to use it yet.", "sudo groupadd -f --system i2c && sudo usermod -aG i2c $USER   (then log out and in)".to_string())
}

fn check_font(distro: &Distro) -> Check {
    let name = "Atkinson Hyperlegible Next";
    if output_of("fc-list", &[":", "family"]).unwrap_or_default().contains(name) {
        return pass("Font", format!("{name} is installed"));
    }
    // Waxwing comes with the font, so copying it always works.
    let ours = ["assets/fonts", "fonts"].map(|folder| waxwing_proto::share_dir().join(folder)).into_iter().find(|folder| folder.is_dir());
    let fix = match ours {
        Some(folder) => format!("mkdir -p ~/.local/share/fonts && cp {}/*.ttf ~/.local/share/fonts/ && fc-cache -f", folder.display()),
        None => distro.install("font"),
    };
    warning("Font", format!("{name} is missing, so another font is used."), fix)
}

// ------------------------------------------------------------- screens and graphics

fn files_in(folder: &str) -> Vec<PathBuf> {
    let mut files: Vec<PathBuf> = fs::read_dir(folder).into_iter().flatten().flatten().map(|entry| entry.path()).collect();
    files.sort();
    files
}

fn file_name(path: &Path) -> String {
    path.file_name().unwrap_or_default().to_string_lossy().to_string()
}

/// Opens the file to see if we may write to it, but doesn't change it.
fn can_write(path: &Path) -> bool {
    fs::OpenOptions::new().write(true).open(path).is_ok()
}

fn check_brightness(distro: &Distro) -> Check {
    let screens = files_in("/sys/class/backlight");
    if screens.is_empty() {
        return pass("Screen brightness", "no built-in screen here");
    }
    // logind lets the person at the screen change it without extra rights.
    let has_logind = Path::new("/run/systemd/seats").exists();
    if has_logind || screens.iter().any(|screen| can_write(&screen.join("brightness"))) {
        return pass("Screen brightness", "you can change it");
    }
    let fix = format!("{} && sudo usermod -aG video $USER   (then log out and in)", distro.install("brightnessctl"));
    warning("Screen brightness", "You aren't allowed to change it yet.", fix)
}

/// The kernel driver of every graphics card, like ["amdgpu", "nvidia"].
fn graphics_drivers() -> Vec<String> {
    let mut drivers = Vec::new();
    for card in files_in("/sys/class/drm") {
        // card0 is a card, but card0-DP-1 is a plug on it.
        let name = file_name(&card);
        if !name.starts_with("card") || name.contains('-') {
            continue;
        }
        if let Ok(driver) = fs::read_link(card.join("device/driver")) {
            let driver = file_name(&driver);
            if !drivers.contains(&driver) {
                drivers.push(driver);
            }
        }
    }
    drivers
}

fn check_graphics(distro: &Distro) -> Vec<Check> {
    let drivers = graphics_drivers();
    if drivers.is_empty() {
        let fix = "install the driver for your graphics card. In a virtual machine, turn on 3D acceleration".to_string();
        return vec![fail("Graphics", "No graphics driver is loaded, and niri needs one.", fix)];
    }
    let mut checks = vec![pass("Graphics", format!("driver: {}", drivers.join(", ")))];
    if drivers.iter().any(|driver| driver.starts_with("nvidia")) {
        checks.push(check_nvidia_profile(distro));
    }
    checks
}

/// Makes the NVIDIA driver give memory back. From the niri wiki.
const NVIDIA_PROFILE: &str = r#"{"rules":[{"pattern":{"feature":"procname","matches":"niri"},"profile":"Limit Free Buffer Pool On Wayland Compositors"}],"profiles":[{"name":"Limit Free Buffer Pool On Wayland Compositors","settings":[{"key":"GLVidHeapReuseRatio","value":0}]}]}"#;

/// Is this the profile, and is it for niri?
fn is_nvidia_profile(text: &str) -> bool {
    text.contains("GLVidHeapReuseRatio") && text.contains("\"niri\"")
}

fn check_nvidia_profile(distro: &Distro) -> Check {
    let mut files = vec![PathBuf::from("/etc/nvidia/nvidia-application-profiles-rc")];
    files.extend(files_in("/etc/nvidia/nvidia-application-profiles-rc.d"));
    files.extend(files_in("/usr/share/nvidia"));
    let home = waxwing_proto::home().join(".nv/nvidia-application-profiles-rc");
    files.extend(files_in(&format!("{}.d", home.display())));
    files.push(home);

    if files.iter().any(|file| is_nvidia_profile(&fs::read_to_string(file).unwrap_or_default())) {
        return pass("NVIDIA memory", "the profile for niri is there");
    }
    let place = "nvidia/nvidia-application-profiles-rc.d";
    let fix = if distro.family == "nixos" {
        format!("add this to configuration.nix, then run sudo nixos-rebuild switch:  environment.etc.\"{place}/50-niri.json\".text = ''{NVIDIA_PROFILE}'';")
    } else if waxwing_proto::share_dir().join("nvidia/50-waxwing-niri.json").is_file() {
        let ours = waxwing_proto::share_dir().join("nvidia/50-waxwing-niri.json");
        format!("sudo mkdir -p /etc/{place} && sudo cp {} /etc/{place}/   (then log out and in)", ours.display())
    } else {
        format!("sudo mkdir -p /etc/{place} && echo '{NVIDIA_PROFILE}' | sudo tee /etc/{place}/50-niri.json   (then log out and in)")
    };
    warning("NVIDIA memory", "niri can use up to 1 GB of graphics memory without a small driver profile.", fix)
}

// ----------------------------------------------------------------------- settings

fn check_config() -> Vec<Check> {
    let Ok(known) = topics() else {
        return vec![warning("Settings", "Waxwing isn't running, so your settings weren't checked.", "waxwing start".to_string())];
    };
    let empty = Value::Null;
    let read = |name: &str| known.get(name).unwrap_or(&empty);
    let mut checks = Vec::new();
    for problem in items(&read("config_info")["problems"]) {
        let file = waxwing_proto::config_dir().join("waxwing.toml");
        checks.push(warning("Settings", problem.as_str().unwrap_or(""), format!("edit {}", file.display())));
    }
    if read("niri")["config_failed"] == true {
        let file = waxwing_proto::config_dir().join("niri/config.kdl");
        checks.push(fail("niri config", "niri can't read its config, so your last changes aren't used.", format!("niri validate -c {}", file.display())));
    }
    if checks.is_empty() {
        checks.push(pass("Settings", "no mistakes found"));
    }
    checks
}

// ------------------------------------------------------------------------ printing

fn check_everything(distro: &Distro) -> Vec<Check> {
    let mut checks = vec![check_niri(distro), check_quickshell(distro)];
    checks.extend(check_graphics(distro));
    checks.extend(check_portals(distro));
    checks.push(check_pam(distro));
    checks.push(check_xwayland(distro));
    checks.push(check_sound(distro));
    checks.extend(check_services(distro));
    checks.extend(check_programs(distro));
    checks.extend(check_extras(distro));
    checks.push(check_font(distro));
    checks.push(check_brightness(distro));
    checks.extend(check_config());
    checks
}

fn word_for(state: State) -> &'static str {
    match state {
        State::Pass => "pass",
        State::Warning => "warning",
        State::Fail => "fail",
    }
}

/// Every check as text. The word is always there, so nobody needs the colour.
fn write_out(checks: &[Check], in_colour: bool) -> String {
    let mut text = String::new();
    for check in checks {
        let word = format!("{:<8}", word_for(check.state));
        let word = match check.state {
            _ if !in_colour => word,
            State::Pass => format!("\x1b[32m{word}\x1b[0m"),
            State::Warning => format!("\x1b[33m{word}\x1b[0m"),
            State::Fail => format!("\x1b[31m{word}\x1b[0m"),
        };
        text += &format!("{word} {}: {}\n", check.name, check.text);
        if let Some(fix) = &check.fix {
            text += &format!("         {fix}\n");
        }
    }
    text
}

fn count(checks: &[Check], state: State) -> usize {
    checks.iter().filter(|check| check.state == state).count()
}

pub fn run(report_path: Option<&Path>, as_json: bool) -> Done {
    let distro = distro::read();
    let checks = check_everything(&distro);
    let (fails, warnings) = (count(&checks, State::Fail), count(&checks, State::Warning));

    if as_json {
        let list: Vec<Value> = checks.iter().map(|c| json!({ "name": c.name, "state": word_for(c.state), "text": c.text, "fix": c.fix })).collect();
        say_json(&json!({ "system": distro.name, "checks": list }));
    } else {
        say(format!("Checking Waxwing on {}\n", distro.name));
        say(write_out(&checks, on_a_screen()));
        if fails + warnings == 0 {
            say("Everything looks good.");
        } else {
            say(format!("To fix: {fails}. Nice to have: {warnings}. The line under each one is what to run."));
        }
    }
    if let Some(path) = report_path {
        report::save(path, &distro.name, &write_out(&checks, false))?;
        // Standard error, so --json output stays clean.
        eprintln!("Saved a report in {}. Names are taken out, but read it before you share it.", path.display());
    }
    if fails > 0 {
        return Err("Some things need fixing before Waxwing works well.".to_string());
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    fn here() -> Distro {
        distro::read()
    }

    #[test]
    fn versions() {
        assert_eq!(find_version("niri 26.12 (v26.12)"), Some((26, 12)));
        assert_eq!(find_version("niri 26.04 (8ed0da4)"), Some((26, 4)));
        assert_eq!(find_version("Quickshell 0.3.2 (revision 9b0f, distributed by x)"), Some((0, 3)));
        assert_eq!(find_version("quickshell v0.3-beta"), Some((0, 3)));
        assert_eq!(find_version("niri unstable 2026-12-01"), None);
        assert_eq!(find_version(""), None);
    }

    #[test]
    fn niri_needs_to_be_new_enough() {
        let state = |version| judge_niri(version, &here()).state;
        assert_eq!(state(Some((26, 12))), State::Pass);
        assert_eq!(state(Some((27, 1))), State::Pass);
        assert_eq!(state(Some((26, 4))), State::Warning);
        assert_eq!(state(Some((25, 11))), State::Fail);
        assert_eq!(state(None), State::Fail);
    }

    #[test]
    fn file_pickers() {
        assert!(has_other_file_picker("[preferred]\ndefault=gnome;gtk;\norg.freedesktop.impl.portal.FileChooser=gtk;\n"));
        assert!(!has_other_file_picker("[preferred]\ndefault=gnome;gtk;\n"));
        assert!(!has_other_file_picker("org.freedesktop.impl.portal.FileChooser=gnome;gtk;"));
        assert!(!has_other_file_picker("# org.freedesktop.impl.portal.FileChooser=gtk;"));
    }

    #[test]
    fn our_nvidia_profile_is_right() {
        let packaged = include_str!("../../../session/nvidia/50-waxwing-niri.json");
        assert!(is_nvidia_profile(packaged));
        assert!(serde_json::from_str::<Value>(NVIDIA_PROFILE).is_ok());
        assert!(is_nvidia_profile(NVIDIA_PROFILE));
        assert!(!is_nvidia_profile(&NVIDIA_PROFILE.replace("niri", "sway")));
        // It goes inside '...' in the terminal.
        assert!(!NVIDIA_PROFILE.contains('\''));
    }

    #[test]
    fn results_as_text() {
        let checks = [pass("A", "good"), fail("B", "bad", "run this".to_string())];
        assert_eq!(write_out(&checks, false), "pass     A: good\nfail     B: bad\n         run this\n");
        assert_eq!(count(&checks, State::Fail), 1);
    }
}
