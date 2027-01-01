//! Starting and stopping the desktop, the lock screen and the Settings app.

use crate::process::{self, find_mine, find_showing, lock_holder, log_file, start_detached, wait_for};
use crate::talk::{daemon_is_running, items, listen, say, say_json, tell, text, topic, topics, Done};
use serde_json::{json, Value};
use signal_hook::consts::{SIGHUP, SIGINT, SIGTERM};
use signal_hook::iterator::Signals;
use std::io::BufRead;
use std::path::{Path, PathBuf};
use std::process::{Command, ExitStatus};
use std::time::{Duration, Instant};

const SHELL_LOCK: &str = "shell.pid";
const LOCK_LOCK: &str = "lock.pid";
const SETTINGS_LOCK: &str = "settings.pid";
const UNITS: [&str; 3] = ["waxwing-shell.service", "waxwingd.service", "waxwing.target"];

/// This many crashes in a minute means something is really wrong.
const TOO_MANY: usize = 3;

// ------------------------------------------------------------------- Quickshell

/// The command that opens one of our QML files, or why that can't work.
fn quickshell(file: &str) -> Result<Command, String> {
    let program = process::first_program(&["quickshell", "qs"])
        .ok_or("Quickshell isn't installed, and Waxwing needs it. To see how to install it, run: waxwing doctor")?;
    let path = waxwing_proto::share_dir().join("shell").join(file);
    if !path.is_file() {
        return Err(format!("{} is missing. Install Waxwing again.", path.display()));
    }
    let mut command = Command::new(program);
    command.arg("-p").arg(path);
    Ok(command)
}

/// Runs a QML file until it closes.
fn run_quickshell(file: &str, safe_mode: bool, pid_file: Option<&str>) -> Result<ExitStatus, String> {
    let mut command = quickshell(file)?;
    // Quickshell normally restarts itself after a crash. Then we would never
    // notice, so turn that off and do it here.
    command.env("QS_DISABLE_CRASH_HANDLER", "1").env_remove("WAXWING_SAFE_MODE");
    if safe_mode {
        command.env("WAXWING_SAFE_MODE", "1");
    }
    let mut child = command.spawn().map_err(|e| format!("Couldn't start Quickshell: {e}"))?;
    if let Some(name) = pid_file {
        process::give_lock(name, child.id());
    }
    child.wait().map_err(|e| e.to_string())
}

/// Counts the crashes in the last minute.
fn recent(crashes: &[Instant], now: Instant) -> usize {
    crashes.iter().filter(|time| now.duration_since(**time) < Duration::from_secs(60)).count()
}

/// True when niri has closed, so there's no screen to draw on.
fn screen_is_gone() -> bool {
    let Ok(name) = std::env::var("WAYLAND_DISPLAY") else { return true };
    let folder = std::env::var("XDG_RUNTIME_DIR").unwrap_or_default();
    // join() keeps a full path as it is, and WAYLAND_DISPLAY can be one.
    !Path::new(&folder).join(name).exists()
}

/// Keeps the bar and panels running. The systemd unit calls this.
pub fn run_shell() -> Done {
    if !process::take_lock(SHELL_LOCK)? {
        say("The bar and panels are already running.");
        return Ok(());
    }
    close_shell_with_us()?;
    let result = keep_shell_running();
    process::drop_lock("quickshell.pid");
    process::drop_lock(SHELL_LOCK);
    result
}

/// When systemd (or "waxwing stop") closes this program, close Quickshell too.
/// Without this the bar would stay on the screen with nobody watching it.
fn close_shell_with_us() -> Done {
    let mut signals = Signals::new([SIGTERM, SIGINT, SIGHUP]).map_err(|e| format!("Couldn't listen for signals: {e}"))?;
    std::thread::spawn(move || {
        if signals.forever().next().is_some() {
            if let Some(pid) = lock_holder("quickshell.pid") {
                process::stop_process(pid);
            }
            process::drop_lock("quickshell.pid");
            process::drop_lock(SHELL_LOCK);
            std::process::exit(0);
        }
    });
    Ok(())
}

fn keep_shell_running() -> Done {
    let mut crashes = Vec::new();
    let mut safe_mode = false;
    loop {
        let status = run_quickshell("shell.qml", safe_mode, Some("quickshell.pid"))?;
        if status.success() || screen_is_gone() {
            return Ok(());
        }
        eprintln!("waxwing: the shell stopped ({status}), starting it again.");
        crashes.push(Instant::now());
        if recent(&crashes, Instant::now()) >= TOO_MANY {
            if safe_mode {
                return Err(format!("The shell keeps crashing, even in safe mode. The log is {}.", log_file("shell").display()));
            }
            eprintln!("waxwing: that was {TOO_MANY} crashes in a minute, so this time without plugins and with default settings.");
            safe_mode = true;
            crashes.clear();
        }
        std::thread::sleep(Duration::from_millis(500));
    }
}

// ----------------------------------------------------------------- start and stop

/// True when systemd should start things for us. The units do nothing outside
/// a Waxwing session, and when you run Waxwing from the source folder they
/// would start the wrong files.
fn uses_systemd() -> bool {
    let in_our_session = std::env::var("WAXWING_SESSION").is_ok_and(|value| value == "1");
    // Having the files isn't enough. Your own systemd has to be running too.
    let running = std::env::var("XDG_RUNTIME_DIR").is_ok_and(|folder| Path::new(&folder).join("systemd/private").exists());
    in_our_session && running && std::env::var("WAXWING_SHARE").is_err() && process::works("systemctl", &["--user", "cat", UNITS[0]])
}

fn shell_pid() -> Option<u32> {
    lock_holder(SHELL_LOCK).or_else(|| find_showing("shell/shell.qml"))
}

/// waxwingd is normally in the same folder as this program.
fn daemon_program() -> Result<PathBuf, String> {
    let next_to_us = std::env::current_exe().ok().map(|path| path.with_file_name("waxwingd"));
    next_to_us
        .filter(|path| path.is_file())
        .or_else(|| process::find_program("waxwingd"))
        .ok_or("waxwingd isn't installed. Install Waxwing again.".to_string())
}

/// This same program, to run it again in the background.
fn myself() -> Result<Command, String> {
    let path = std::env::current_exe().map_err(|e| format!("Couldn't find the waxwing program: {e}"))?;
    Ok(Command::new(path))
}

pub fn start() -> Done {
    if screen_is_gone() {
        return Err("There's no Wayland screen here. Log in to Waxwing first, then run this in a terminal there.".to_string());
    }
    if daemon_is_running() && shell_pid().is_some() {
        say("Waxwing is already running.");
        return Ok(());
    }

    if uses_systemd() {
        let output = Command::new("systemctl").args(["--user", "start", "waxwing.target"]).output().map_err(|e| e.to_string())?;
        if !output.status.success() {
            return Err(format!("systemd couldn't start Waxwing: {}", String::from_utf8_lossy(&output.stderr).trim()));
        }
        let up = || daemon_is_running() && shell_pid().is_some();
        if !wait_for(Duration::from_secs(8), up) {
            return Err("Waxwing didn't start. To see why, run: journalctl --user -b -u waxwingd -u waxwing-shell".to_string());
        }
        say("Waxwing is running.");
        return Ok(());
    }

    if !daemon_is_running() {
        start_detached(&mut Command::new(daemon_program()?), "waxwingd")?;
        if !wait_for(Duration::from_secs(8), daemon_is_running) {
            return Err(format!("waxwingd didn't start. The reason should be in {}.", log_file("waxwingd").display()));
        }
    }
    if shell_pid().is_none() {
        quickshell("shell.qml")?; // says what's missing before we go on
        start_detached(myself()?.arg("run-shell"), "shell")?;
        if !wait_for(Duration::from_secs(3), || shell_pid().is_some()) {
            return Err(format!("The bar and panels didn't start. The reason should be in {}.", log_file("shell").display()));
        }
    }
    say("Waxwing is running.");
    Ok(())
}

/// Stops everything except the lock screen, which has to stay.
fn stop_everything() -> Result<bool, String> {
    let mut stopped = false;
    if uses_systemd() {
        // Some of these might not be running, and that's fine.
        for unit in UNITS {
            stopped |= process::works("systemctl", &["--user", "is-active", "--quiet", unit]);
            process::works("systemctl", &["--user", "stop", unit]);
        }
    }
    // The one that restarts the shell has to go first.
    let find: [fn() -> Option<u32>; 3] = [
        || lock_holder(SHELL_LOCK),
        || lock_holder("quickshell.pid").or_else(|| find_showing("shell/shell.qml")),
        || find_mine("waxwingd"),
    ];
    for find_next in find {
        if let Some(pid) = find_next() {
            stopped = true;
            if !process::stop_process(pid) {
                return Err(format!("Process {pid} won't close. End it with: kill -9 {pid}"));
            }
        }
    }
    process::drop_lock(SHELL_LOCK);
    process::drop_lock("quickshell.pid");
    Ok(stopped)
}

pub fn stop() -> Done {
    let stopped = stop_everything()?;
    say(if stopped { "Waxwing stopped. Start it again with: waxwing start" } else { "Waxwing wasn't running." });
    Ok(())
}

pub fn restart() -> Done {
    if screen_is_gone() {
        return Err("There's no Wayland screen here, so nothing was restarted.".to_string());
    }
    if uses_systemd() {
        // One command for both, because this might be running inside the shell.
        // Stopping the shell would stop us too, before we could start it again.
        process::works("systemctl", &["--user", "restart", "waxwingd.service", UNITS[0]]);
        return start();
    }
    stop_everything()?;
    start()
}

pub fn status(as_json: bool) -> Done {
    let known = topics().ok();
    let shell = shell_pid().is_some();
    let empty = Value::Null;
    let read = |name: &str| known.as_ref().and_then(|all| all.get(name)).unwrap_or(&empty);
    let problems = items(&read("config_info")["problems"]);
    let niri = &read("hello")["niri"];

    if as_json {
        say_json(&json!({
            "version": env!("CARGO_PKG_VERSION"),
            "daemon": known.is_some(),
            "shell": shell,
            "locked": lock_holder(LOCK_LOCK).is_some(),
            "niri": niri,
            "problems": problems,
        }));
    } else {
        say(format!("Waxwing {}", env!("CARGO_PKG_VERSION")));
        say(format!("waxwingd:        {}", if known.is_some() { "running" } else { "not running" }));
        say(format!("bar and panels:  {}", if shell { "running" } else { "not running" }));
        if let (Some(major), Some(minor)) = (niri[0].as_u64(), niri[1].as_u64()) {
            say(format!("niri:            {major}.{minor:02}"));
        }
        for problem in problems {
            say(format!("settings:        {}", problem.as_str().unwrap_or("")));
        }
    }
    if known.is_none() || !shell {
        return Err("Something isn't running. Start it with: waxwing start".to_string());
    }
    Ok(())
}

// ------------------------------------------------------------------------ locking

/// The PAM file that checks your password. Without one nobody could unlock.
pub fn pam_file() -> Option<&'static str> {
    ["/etc/pam.d/waxwing", "/usr/lib/pam.d/waxwing", "/etc/pam.d/login"].into_iter().find(|path| Path::new(path).is_file())
}

pub fn lock(wait: bool) -> Done {
    if pam_file().is_none() {
        return Err("Not locking, because you couldn't unlock again. The file that checks your password, /etc/pam.d/waxwing, is missing. \
                    To see how to fix it, run: waxwing doctor"
            .to_string());
    }
    if screen_is_gone() {
        return Err("There's no Wayland screen here to lock.".to_string());
    }
    quickshell("lock.qml")?;

    if process::take_lock(LOCK_LOCK)? {
        // If an old lock screen crashed, waxwingd might still think we're locked.
        if wait && topic("locked").is_ok_and(|locked| locked == true) {
            tell("locked", json!({ "on": false })).ok();
        }
        match start_detached(myself()?.arg("run-lock"), "lock") {
            Ok(pid) => process::give_lock(LOCK_LOCK, pid),
            Err(problem) => {
                process::drop_lock(LOCK_LOCK);
                return Err(problem);
            }
        }
    }
    if wait { wait_until_locked() } else { Ok(()) }
}

fn wait_until_locked() -> Done {
    let too_slow = format!("The lock screen didn't show up, so the screen may not be locked. The log is {}.", log_file("lock").display());
    let start = Instant::now();
    let news = listen().map_err(|_| "The lock screen was started, but waxwingd isn't running, so there's no way to check that it worked.")?;
    for line in news.lines() {
        let line = line.map_err(|_| too_slow.clone())?;
        let message: Value = serde_json::from_str(&line).unwrap_or_default();
        if message["topic"] == "locked" && message["data"] == true {
            return Ok(());
        }
        if start.elapsed() > Duration::from_secs(10) {
            break;
        }
    }
    Err(too_slow)
}

/// Runs the lock screen, and brings it back if it crashes. niri keeps the
/// screen locked after a crash, so without this you couldn't get back in.
pub fn run_lock() -> Done {
    let mut crashes = Vec::new();
    // If it stayed up for a while, the screen was really locked.
    let mut has_worked = false;
    let result = loop {
        let started = Instant::now();
        match run_quickshell("lock.qml", false, None) {
            Ok(status) if status.success() || screen_is_gone() => break Ok(()),
            Ok(status) => eprintln!("waxwing: the lock screen stopped ({status}), starting it again."),
            Err(problem) => break Err(problem),
        }
        has_worked |= started.elapsed() > Duration::from_secs(10);
        crashes.push(Instant::now());
        if recent(&crashes, Instant::now()) >= TOO_MANY {
            // Only give up if it never managed to lock.
            if !has_worked && !topic("locked").is_ok_and(|locked| locked == true) {
                break Err("The lock screen doesn't start, so the screen isn't locked.".to_string());
            }
            std::thread::sleep(Duration::from_secs(2));
        }
    };
    process::drop_lock(LOCK_LOCK);
    result
}

// ------------------------------------------------------------------- Settings app

pub fn settings(page: Option<&str>) -> Done {
    // It's quicker to open it again than to tell it to change pages. Every
    // change is saved right away, so nothing gets lost.
    if let (Some(pid), Some(_)) = (lock_holder(SETTINGS_LOCK), page) {
        process::stop_process(pid);
    }
    if !process::take_lock(SETTINGS_LOCK)? {
        // Only one can be open, so bring that one to the front.
        let pid = lock_holder(SETTINGS_LOCK);
        let niri = topic("niri")?;
        if let Some(window) = items(&niri["windows"]).iter().find(|window| window["pid"] == json!(pid)) {
            tell("niri", json!({ "action": "FocusWindow", "args": { "id": window["id"] } }))?;
        }
        say("Settings is already open.");
        return Ok(());
    }
    let result = quickshell("settings.qml").and_then(|mut command| {
        command.env("WAXWING_PAGE", page.unwrap_or(""));
        start_detached(&mut command, "settings")
    });
    match result {
        Ok(pid) => {
            process::give_lock(SETTINGS_LOCK, pid);
            Ok(())
        }
        Err(problem) => {
            process::drop_lock(SETTINGS_LOCK);
            Err(problem)
        }
    }
}

/// Opens the small editor for screenshots.
pub fn annotate(file: &Path) -> Done {
    let file = std::fs::canonicalize(file).map_err(|_| format!("There's no file at {}.", file.display()))?;
    let mut command = quickshell("annotate.qml")?;
    command.env("WAXWING_PICTURE", file);
    start_detached(&mut command, "annotate").map(|_| ())
}

/// Opens a terminal. This is the one thing you need when everything else is
/// broken, so it also works without waxwingd.
pub fn terminal(command: &[String]) -> Done {
    if daemon_is_running() {
        return tell("terminal", json!({ "command": command }));
    }
    let known = ["foot", "ghostty", "kitty", "alacritty", "wezterm", "kgx", "gnome-terminal", "konsole", "xfce4-terminal", "xterm"];
    let name = process::first_program(&known).ok_or("No terminal found. Install foot, kitty or Alacritty.")?;
    if !command.is_empty() {
        return Err("Waxwing isn't running, so only an empty terminal can be opened. Start it with: waxwing start".to_string());
    }
    start_detached(&mut Command::new(name), "terminal").map(|_| ())
}

pub fn files() -> Done {
    if !process::has_program("xdg-open") {
        return Err("Opening your files needs xdg-open. Install the xdg-utils package.".to_string());
    }
    start_detached(Command::new("xdg-open").arg(waxwing_proto::home()), "files").map(|_| ())
}

/// Names the focused workspace. An empty name takes the name away.
pub fn name_workspace(name: &str) -> Done {
    if name.trim().is_empty() {
        return tell("niri", json!({ "action": "UnsetWorkspaceName", "args": { "reference": null } }));
    }
    tell("niri", json!({ "action": "SetWorkspaceName", "args": { "name": name.trim(), "workspace": null } }))
}

/// Opens a panel. Plugins can add their own, so check those too.
pub fn panel(what: &str, name: &str) -> Done {
    const PANELS: [&str; 18] = [
        "calendar", "system", "quick", "notifications", "wallpaper", "tray", "media", "capture", "notes", "updates", "drives", "phone",
        "arrangements", "screentime", "todo", "weather", "focus", "battery",
    ];
    if !PANELS.contains(&name) {
        let plugins = crate::talk::ask("plugins.list", json!({}))?;
        if !items(&plugins).iter().any(|plugin| text(plugin, "id") == name && text(plugin, "kind") == "panel") {
            return Err(format!("There's no panel called {name}. Try one of: {}.", PANELS.join(", ")));
        }
    }
    crate::talk::tell_shell("panel", &[what, name])
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn old_crashes_dont_count() {
        let start = Instant::now();
        let later = |seconds: u64| start + Duration::from_secs(seconds);
        let crashes = [start, later(50), later(70)];
        assert_eq!(recent(&crashes, later(71)), 2);
        assert_eq!(recent(&crashes, later(500)), 0);
    }
}
