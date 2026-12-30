//! Finding, starting and stopping programs.
//!
//! Lock files hold a process id. That way we can tell if the program that
//! made the file is still there, even after a crash.

use std::fs;
use std::os::linux::net::SocketAddrExt;
use std::os::unix::fs::{DirBuilderExt, MetadataExt};
use std::os::unix::net::{SocketAddr, UnixListener};
use std::os::unix::process::CommandExt;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::time::{Duration, Instant};

/// Looks through PATH like the terminal does.
pub fn find_program(name: &str) -> Option<PathBuf> {
    let path = std::env::var("PATH").unwrap_or_default();
    path.split(':').filter(|folder| !folder.is_empty()).map(|folder| Path::new(folder).join(name)).find(|file| file.is_file())
}

pub fn has_program(name: &str) -> bool {
    find_program(name).is_some()
}

/// The first one of these that's installed.
pub fn first_program<'a>(names: &[&'a str]) -> Option<&'a str> {
    names.iter().copied().find(|name| has_program(name))
}

/// Runs a program and gives back what it printed, or nothing if it failed.
pub fn output_of(program: &str, args: &[&str]) -> Option<String> {
    let output = Command::new(program).args(args).stdin(Stdio::null()).stderr(Stdio::null()).output().ok()?;
    if !output.status.success() {
        return None;
    }
    Some(String::from_utf8_lossy(&output.stdout).to_string())
}

/// Runs a program and only says if it worked.
pub fn works(program: &str, args: &[&str]) -> bool {
    output_of(program, args).is_some()
}

/// The runtime folder, made if it isn't there yet. Only you can look inside.
pub fn runtime_folder() -> Result<PathBuf, String> {
    let folder = waxwing_proto::runtime_dir();
    fs::DirBuilder::new()
        .recursive(true)
        .mode(0o700)
        .create(&folder)
        .map_err(|e| format!("Couldn't make {}: {e}", folder.display()))?;
    Ok(folder)
}

pub fn log_file(name: &str) -> PathBuf {
    waxwing_proto::state_dir().join(format!("{name}.log"))
}

/// Starts a program that keeps going after this command ends.
/// What it prints goes to a log file.
pub fn start_detached(command: &mut Command, log: &str) -> Result<u32, String> {
    let path = log_file(log);
    if let Some(folder) = path.parent() {
        fs::create_dir_all(folder).map_err(|e| format!("Couldn't make {}: {e}", folder.display()))?;
    }
    // Keep the log from last time, because that's the one with the crash in it.
    fs::rename(&path, path.with_extension("log.old")).ok();
    let file = fs::File::create(&path).map_err(|e| format!("Couldn't write {}: {e}", path.display()))?;
    let copy = file.try_clone().map_err(|e| e.to_string())?;
    let name = command.get_program().to_string_lossy().to_string();
    let child = command
        .stdin(Stdio::null())
        .stdout(file)
        .stderr(copy)
        // Its own group, so Ctrl+C in this terminal doesn't reach it.
        .process_group(0)
        .spawn()
        .map_err(|e| format!("Couldn't start {name}: {e}"))?;
    Ok(child.id())
}

/// The words a program was started with.
fn command_line(pid: u32) -> Vec<String> {
    let data = fs::read(format!("/proc/{pid}/cmdline")).unwrap_or_default();
    data.split(|byte| *byte == 0).filter(|word| !word.is_empty()).map(|word| String::from_utf8_lossy(word).to_string()).collect()
}

/// Every process that belongs to you, in this login.
fn my_processes() -> Vec<u32> {
    let me = fs::metadata("/proc/self").map(|info| info.uid()).unwrap_or(u32::MAX);
    let runtime = format!("XDG_RUNTIME_DIR={}", std::env::var("XDG_RUNTIME_DIR").unwrap_or_default());
    let mut found = Vec::new();
    for entry in fs::read_dir("/proc").into_iter().flatten().flatten() {
        let Ok(pid) = entry.file_name().to_string_lossy().parse::<u32>() else { continue };
        if entry.metadata().map(|info| info.uid()).unwrap_or(0) != me {
            continue;
        }
        let environment = fs::read(format!("/proc/{pid}/environ")).unwrap_or_default();
        if environment.split(|byte| *byte == 0).any(|line| line == runtime.as_bytes()) {
            found.push(pid);
        }
    }
    found
}

/// Finds one of your programs by its file name, like "waxwingd".
pub fn find_mine(name: &str) -> Option<u32> {
    my_processes().into_iter().find(|pid| {
        let words = command_line(*pid);
        words.first().is_some_and(|first| Path::new(first).file_name().is_some_and(|file| file == name))
    })
}

/// Finds a Quickshell that's showing one of our files, like "shell/shell.qml".
pub fn find_showing(file: &str) -> Option<u32> {
    let is_quickshell = |word: &String| word.contains("quickshell") || word == "qs" || word.ends_with("/qs");
    my_processes().into_iter().find(|pid| {
        let words = command_line(*pid);
        words.first().is_some_and(is_quickshell) && words.iter().any(|word| word.ends_with(file))
    })
}

/// Is any program with this name running, no matter whose it is?
pub fn anyone_runs(name: &str) -> bool {
    fs::read_dir("/proc").into_iter().flatten().flatten().any(|entry| {
        let comm = fs::read_to_string(entry.path().join("comm")).unwrap_or_default();
        // Linux cuts this name off after 15 letters.
        !comm.is_empty() && comm.trim_end() == name.chars().take(15).collect::<String>()
    })
}

/// The process id in a lock file, if that process is still one of ours.
pub fn lock_holder(name: &str) -> Option<u32> {
    let text = fs::read_to_string(waxwing_proto::runtime_dir().join(name)).ok()?;
    let pid: u32 = text.trim().parse().ok()?;
    // Linux uses old numbers again, so check that it isn't something else now.
    let ours = command_line(pid).iter().any(|word| word.contains("waxwing") || word.ends_with(".qml"));
    ours.then_some(pid)
}

/// Holds a name that only one process can have. Linux frees it again when
/// the process ends, even after a crash.
fn hold_name(name: &str) -> Option<UnixListener> {
    let full = format!("{}/{name}", waxwing_proto::runtime_dir().display());
    let address = SocketAddr::from_abstract_name(full).ok()?;
    UnixListener::bind_addr(&address).ok()
}

/// Tries to be the only one. Answers false if someone else already is.
pub fn take_lock(name: &str) -> Result<bool, String> {
    let folder = runtime_folder()?;
    // Two commands at the same moment have to wait for each other here, or
    // both could think an old lock file is theirs to replace. Don't wait
    // forever, because locking the screen matters more.
    let mut turn = hold_name(name);
    for _ in 0..50 {
        if turn.is_some() {
            break;
        }
        std::thread::sleep(Duration::from_millis(20));
        turn = hold_name(name);
    }
    if lock_holder(name).is_some() {
        return Ok(false);
    }
    give_lock(name, std::process::id());
    if lock_holder(name).is_none() {
        return Err(format!("Couldn't write in {}.", folder.display()));
    }
    Ok(true)
}

/// Hands a lock over to another process.
pub fn give_lock(name: &str, pid: u32) {
    let folder = waxwing_proto::runtime_dir();
    let temp = folder.join(format!("{name}.{}", std::process::id()));
    if fs::write(&temp, pid.to_string()).is_ok() {
        fs::rename(temp, folder.join(name)).ok();
    }
}

pub fn drop_lock(name: &str) {
    fs::remove_file(waxwing_proto::runtime_dir().join(name)).ok();
}

/// Asks a process to close and waits a moment for it.
pub fn stop_process(pid: u32) -> bool {
    // Every shell has "kill" built in, so this works on tiny systems too.
    works("sh", &["-c", &format!("kill {pid}")]);
    wait_for(Duration::from_secs(4), || command_line(pid).is_empty())
}

/// Checks again and again until something is true, or time runs out.
pub fn wait_for(longest: Duration, ready: impl Fn() -> bool) -> bool {
    let start = Instant::now();
    while !ready() {
        if start.elapsed() > longest {
            return false;
        }
        std::thread::sleep(Duration::from_millis(50));
    }
    true
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn programs_are_found() {
        assert!(has_program("sh"));
        assert!(!has_program("no-such-program-here"));
        assert_eq!(first_program(&["no-such-program-here", "sh"]), Some("sh"));
        assert_eq!(output_of("echo", &["hi"]).as_deref(), Some("hi\n"));
        assert!(!works("false", &[]));
    }

    #[test]
    fn waiting_gives_up() {
        assert!(wait_for(Duration::from_millis(1), || true));
        assert!(!wait_for(Duration::from_millis(60), || false));
    }
}
