//! Little helpers used all over the place.

use std::fs;
use std::io::Write;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::sync::Mutex;

/// Writes a file so it's never half finished. If the power goes out you
/// either have the old file or the new one.
pub fn write_atomic(path: &Path, text: &[u8]) -> Result<(), String> {
    // If the file is a link (people link their dotfiles), write to the real file.
    let real = fs::canonicalize(path).unwrap_or_else(|_| path.to_path_buf());
    let folder = real.parent().ok_or("That path has no folder.")?;
    fs::create_dir_all(folder).map_err(|e| format!("Couldn't make {}: {e}", folder.display()))?;

    let name = real.file_name().unwrap_or_default().to_string_lossy().to_string();
    let temp = folder.join(format!(".{name}.waxwing-new"));
    let result = (|| -> std::io::Result<()> {
        let mut file = fs::File::create(&temp)?;
        file.write_all(text)?;
        file.sync_all()?;
        fs::rename(&temp, &real)
    })();
    result.map_err(|e| format!("Couldn't save {}: {e}", real.display()))
}

/// Turns ~/Pictures into /home/you/Pictures.
pub fn expand(path: &str) -> PathBuf {
    if path == "~" {
        return waxwing_proto::home();
    }
    match path.strip_prefix("~/") {
        Some(rest) => waxwing_proto::home().join(rest),
        None => PathBuf::from(path),
    }
}

/// Is this program installed?
pub fn has_program(name: &str) -> bool {
    let path = std::env::var("PATH").unwrap_or_default();
    path.split(':').any(|folder| !folder.is_empty() && Path::new(folder).join(name).is_file())
}

/// Starts a program and doesn't wait for it.
pub fn start(program: &str, args: &[&str]) -> bool {
    let child = Command::new(program)
        .args(args)
        .stdin(Stdio::null())
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .spawn();
    match child {
        Ok(mut child) => {
            // Wait in another thread so finished programs don't pile up.
            std::thread::spawn(move || child.wait());
            true
        }
        Err(_) => false,
    }
}

/// Runs a program, waits, and gives back what it printed.
pub fn output_of(program: &str, args: &[&str]) -> Option<String> {
    let output = Command::new(program).args(args).stdin(Stdio::null()).stderr(Stdio::null()).output().ok()?;
    if !output.status.success() {
        return None;
    }
    Some(String::from_utf8_lossy(&output.stdout).to_string())
}

/// Reads a small file like the ones in /sys, without the newline at the end.
pub fn read_trim(path: &Path) -> Option<String> {
    fs::read_to_string(path).ok().map(|text| text.trim().to_string())
}

pub fn read_number(path: &Path) -> Option<f64> {
    read_trim(path)?.parse().ok()
}

/// Seconds since 1970.
pub fn now() -> u64 {
    std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs()).unwrap_or(0)
}

/// Makes a short name out of any text, always the same one for the same text.
/// (This is the FNV-1a hash. It's not for security.)
pub fn short_hash(data: &[u8]) -> String {
    let mut hash: u64 = 0xcbf29ce484222325;
    for byte in data {
        hash ^= *byte as u64;
        hash = hash.wrapping_mul(0x100000001b3);
    }
    format!("{hash:016x}")
}

/// Prints to the log with our name in front.
pub fn log(text: &str) {
    eprintln!("waxwingd: {text}");
}

/// Opens a picture and makes it small. A photo needs about 30 MB while it's
/// open, so only one can be open at a time.
pub fn small_picture(path: &Path, width: u32, height: u32) -> Result<image::RgbImage, String> {
    static ONE_AT_A_TIME: Mutex<()> = Mutex::new(());
    let _turn = ONE_AT_A_TIME.lock().unwrap_or_else(|broken| broken.into_inner());
    let picture = image::ImageReader::open(path)
        .and_then(|reader| reader.with_guessed_format())
        .map_err(|e| format!("Couldn't open {}: {e}", path.display()))?
        .decode()
        .map_err(|e| format!("Couldn't read {}: {e}", path.display()))?;
    let small = picture.thumbnail(width, height).to_rgb8();
    Ok(small)
}

/// glibc likes to keep freed memory for later. These two settings make it hand
/// big pieces, like opened photos, straight back.
pub fn save_memory() {
    #[cfg(target_env = "gnu")]
    unsafe {
        libc::mallopt(libc::M_MMAP_THRESHOLD, 256 * 1024);
        libc::mallopt(libc::M_ARENA_MAX, 2);
    }
}
