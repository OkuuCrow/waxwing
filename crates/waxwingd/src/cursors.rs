//! Mouse cursor themes: which ones you have, and what they look like.
//! Getting new ones happens in store.rs.

use crate::store::{title, folders, MARK};
use crate::util;
use serde_json::{json, Value};
use std::fs;
use std::io::Read;
use std::path::{Component, Path};

// -------------------------------------------------------------------- reading cursor files

struct Picture {
    width: u32,
    height: u32,
    /// Red, green, blue, alpha
    pixels: Vec<u8>,
}

/// Reads one picture from an Xcursor file: the smallest one that's at least
/// this big, or the biggest there is.
fn read_cursor(data: &[u8], wanted: u32) -> Option<Picture> {
    let number = |at: usize| Some(u32::from_le_bytes(data.get(at..at + 4)?.try_into().ok()?));
    if data.get(..4)? != b"Xcur" {
        return None;
    }
    let start = number(4)? as usize;
    let count = number(12)?.min(4096) as usize;
    let mut best: Option<(u32, usize)> = None;
    for i in 0..count {
        let line = start.checked_add(i * 12)?;
        let (kind, size, place) = (number(line)?, number(line + 4)?, number(line + 8)? as usize);
        if kind != 0xfffd_0002 {
            continue; // a comment
        }
        let better = match best {
            None => true,
            Some((old, _)) => if old < wanted { size > old } else { size >= wanted && size < old },
        };
        if better {
            best = Some((size, place));
        }
    }
    let (_, place) = best?;
    let (width, height) = (number(place.checked_add(16)?)?, number(place + 20)?);
    if width == 0 || height == 0 || width > 1024 || height > 1024 {
        return None;
    }
    let from = place + number(place)? as usize;
    let raw = data.get(from..from.checked_add((width * height * 4) as usize)?)?;
    // They're stored as blue, green, red, alpha, with the colour already made
    // darker where it's see-through. A PNG wants it the other way.
    let mut pixels = Vec::with_capacity(raw.len());
    for dot in raw.chunks_exact(4) {
        let alpha = dot[3] as u32;
        let full = |value: u8| (value as u32 * 255).checked_div(alpha).unwrap_or(0).min(255) as u8;
        pixels.extend([full(dot[2]), full(dot[1]), full(dot[0]), dot[3]]);
    }
    Some(Picture { width, height, pixels })
}

pub fn is_cursor(path: &Path) -> bool {
    let mut first = [0; 4];
    fs::File::open(path).and_then(|mut file| file.read_exact(&mut first)).is_ok() && &first == b"Xcur"
}

/// The cursors in the preview, each with its older names.
const SHOWN: [&[&str]; 6] = [
    &["default", "left_ptr", "arrow"],
    &["pointer", "hand2", "hand1", "pointing_hand"],
    &["text", "xterm", "ibeam"],
    &["wait", "watch"],
    &["move", "fleur", "size_all"],
    &["ew-resize", "sb_h_double_arrow", "h_double_arrow", "size_hor"],
];

/// Makes one picture of six cursors next to each other.
fn preview(theme: &Path) -> Option<String> {
    const CELL: u32 = 64;
    let folder = theme.join("cursors");
    let changed = fs::metadata(&folder).and_then(|info| info.modified()).ok()?.duration_since(std::time::UNIX_EPOCH).ok()?.as_secs();
    let name = util::short_hash(format!("{}{changed}", theme.display()).as_bytes());
    let target = waxwing_proto::cache_dir().join("cursors").join(format!("{name}.png"));
    if target.is_file() {
        return Some(target.to_string_lossy().to_string());
    }
    let mut strip = image::RgbaImage::new(CELL * SHOWN.len() as u32, CELL);
    let mut any = false;
    for (i, names) in SHOWN.iter().enumerate() {
        let Some(picture) = names.iter().find_map(|name| read_cursor(&fs::read(folder.join(name)).ok()?, 48)) else { continue };
        let Some(mut small) = image::RgbaImage::from_raw(picture.width, picture.height, picture.pixels) else { continue };
        if small.width() > CELL || small.height() > CELL {
            let most = small.width().max(small.height()) as f32 / CELL as f32;
            small = image::imageops::resize(&small, (small.width() as f32 / most) as u32, (small.height() as f32 / most) as u32, image::imageops::FilterType::Triangle);
        }
        let x = i as u32 * CELL + (CELL - small.width()) / 2;
        image::imageops::overlay(&mut strip, &small, x as i64, ((CELL - small.height()) / 2) as i64);
        any = true;
    }
    if !any {
        return None;
    }
    let mut png = std::io::Cursor::new(Vec::new());
    strip.write_to(&mut png, image::ImageFormat::Png).ok()?;
    util::write_atomic(&target, png.get_ref()).ok()?;
    Some(target.to_string_lossy().to_string())
}

// -------------------------------------------------------------------- the ones you have

/// [{id, name, preview, mine}]
pub fn list() -> Value {
    let mut found: Vec<(String, Value)> = Vec::new();
    for folder in folders() {
        for entry in fs::read_dir(&folder).into_iter().flatten().flatten() {
            let id = entry.file_name().to_string_lossy().to_string();
            let theme = entry.path();
            // "default" only points at another theme.
            if id == "default" || found.iter().any(|(other, _)| *other == id) || !theme.join("cursors").is_dir() {
                continue;
            }
            let Some(picture) = preview(&theme) else { continue };
            found.push((id.clone(), json!({ "id": id, "name": title(&theme).unwrap_or(id.replace(['-', '_'], " ")), "preview": picture, "mine": theme.join(MARK).is_file() })));
        }
    }
    // Ours first, then by name.
    found.sort_by_key(|(id, _)| (!id.starts_with("Waxwing"), id.to_lowercase()));
    Value::Array(found.into_iter().map(|(_, item)| item).collect())
}

/// Is there a theme with cursors in this folder?
pub fn is_theme(folder: &Path) -> bool {
    fs::read_dir(folder.join("cursors")).into_iter().flatten().flatten().any(|entry| is_cursor(&entry.path()))
}

/// Takes the cursors out of an unpacked theme. Nothing else comes along.
pub fn take(theme: &Path, root: &Path, target: &Path) -> Result<(), String> {
    let cursors = target.join("cursors");
    fs::create_dir_all(&cursors).map_err(|e| format!("Couldn't make {}: {e}", cursors.display()))?;
    for entry in fs::read_dir(theme.join("cursors")).into_iter().flatten().flatten() {
        let (from, to) = (entry.path(), cursors.join(entry.file_name()));
        // Where does it really point? It has to stay inside the download.
        let Ok(real) = fs::canonicalize(&from) else { continue };
        if !real.starts_with(root) || !is_cursor(&real) {
            continue;
        }
        // A link to its neighbour stays a link. That saves a lot of space.
        let neighbour = fs::read_link(&from).ok().filter(|link| {
            let mut parts = link.components();
            matches!(parts.next(), Some(Component::Normal(_))) && parts.next().is_none()
        });
        let result = match neighbour {
            Some(link) => std::os::unix::fs::symlink(link, &to),
            None => fs::copy(&real, &to).map(|_| ()),
        };
        result.map_err(|e| format!("Couldn't copy a cursor: {e}"))?;
    }
    Ok(())
}

#[cfg(test)]
pub mod tests {
    use super::*;

    /// A cursor file with one grey dot for each size.
    pub fn cursor(sizes: &[u32]) -> Vec<u8> {
        let mut head = b"Xcur".to_vec();
        for value in [16, 0x10000, sizes.len() as u32] {
            head.extend(value.to_le_bytes());
        }
        let mut body = Vec::new();
        for size in sizes {
            let place = (16 + sizes.len() * 12 + body.len()) as u32;
            for value in [0xfffd_0002, *size, place] {
                head.extend(value.to_le_bytes());
            }
            for value in [36, 0xfffd_0002, *size, 1, 1, 1, 0, 0, 0] {
                body.extend(u32::to_le_bytes(value));
            }
            body.extend([10, 20, 40, 127]);
        }
        head.extend(body);
        head
    }

    #[test]
    fn reads_cursor_files() {
        let picture = read_cursor(&cursor(&[24, 48, 96]), 32).unwrap();
        assert_eq!((picture.width, picture.pixels), (1, vec![80, 40, 20, 127]));
        // Broken files never crash it.
        let good = cursor(&[24]);
        for length in 0..good.len() {
            assert!(read_cursor(&good[..length], 24).is_none());
        }
        let mut wild = good.clone();
        wild[24..28].copy_from_slice(&u32::MAX.to_le_bytes());
        assert!(read_cursor(&wild, 24).is_none());
    }
}
