//! Gives other apps the same colours. Each app has a template in
//! data/templates, and apps.json says where the finished file goes.
//!
//! We only ever write our own files. An app's real config is only touched
//! when the user presses Connect, and then only one line is added.

use crate::util;
use serde_json::{json, Value};
use std::fs;
use std::path::PathBuf;

fn folder() -> PathBuf {
    waxwing_proto::share_dir().join("data/templates")
}

/// The list from apps.json, plus any the user made in ~/.config/waxwing/templates.
pub fn apps() -> Vec<Value> {
    let mut all = Vec::new();
    for folder in [folder(), waxwing_proto::config_dir().join("templates")] {
        let text = fs::read_to_string(folder.join("apps.json")).unwrap_or_default();
        for mut app in serde_json::from_str::<Vec<Value>>(&text).unwrap_or_default() {
            app["folder"] = json!(folder.to_string_lossy());
            all.push(app);
        }
    }
    all
}

/// Swaps {{tip}} for a real colour. Also {{tip.bare}} without the #,
/// {{tip.rgb}} as "200,81,95" and {{tip.argb}} as "#ffc8515f".
pub fn fill(template: &str, palette: &Value) -> String {
    let mut out = String::new();
    let mut rest = template;
    while let Some(start) = rest.find("{{") {
        out.push_str(&rest[..start]);
        let Some(end) = rest[start..].find("}}") else { break };
        let name = &rest[start + 2..start + end];
        let (name, form) = name.split_once('.').unwrap_or((name, ""));
        let color = match name.strip_prefix('t').and_then(|n| n.parse::<usize>().ok()) {
            Some(number) => palette["terminal"][number].as_str(),
            None => palette[name].as_str(),
        };
        let color = color.unwrap_or("#808080");
        match form {
            "bare" => out.push_str(color.trim_start_matches('#')),
            "argb" => out.push_str(&format!("#ff{}", color.trim_start_matches('#'))),
            "rgb" => {
                let part = |i: usize| u8::from_str_radix(color.get(i..i + 2).unwrap_or("80"), 16).unwrap_or(128);
                out.push_str(&format!("{},{},{}", part(1), part(3), part(5)));
            }
            _ => out.push_str(color),
        }
        rest = &rest[start + end + 2..];
    }
    out.push_str(rest);
    out
}

/// Writes the colour file for every app that's switched on.
pub fn apply(enabled: &[String], palette: &Value) {
    for app in apps() {
        let id = app["id"].as_str().unwrap_or("");
        if !enabled.iter().any(|name| name == id) {
            continue;
        }
        let from = PathBuf::from(app["folder"].as_str().unwrap_or(""));
        for pair in app["files"].as_array().cloned().unwrap_or_default() {
            let (Some(template), Some(target)) = (pair[0].as_str(), pair[1].as_str()) else { continue };
            let Ok(text) = fs::read_to_string(from.join(template)) else { continue };
            if let Err(problem) = util::write_atomic(&util::expand(target), fill(&text, palette).as_bytes()) {
                util::log(&problem);
            }
        }
        // Some programs reload their colours when you poke them.
        let after: Vec<String> = app["after"].as_array().cloned().unwrap_or_default().iter().filter_map(|w| w.as_str().map(String::from)).collect();
        if let Some((program, args)) = after.split_first() {
            util::start(program, &args.iter().map(|a| a.as_str()).collect::<Vec<_>>());
        }
    }
    if enabled.iter().any(|name| name == "gtk") {
        desktop_settings(palette);
    }
}

/// Tells GNOME's settings about light/dark and the closest accent colour, so
/// Flatpak apps and libadwaita follow along.
fn desktop_settings(palette: &Value) {
    let dark = palette["mode"] == "dark";
    let set = |key: &str, value: &str| {
        util::start("gsettings", &["set", "org.gnome.desktop.interface", key, value]);
    };
    set("color-scheme", if dark { "prefer-dark" } else { "prefer-light" });
    // GNOME only has nine accents, so find the closest hue.
    let accents = [("red", 25.0), ("orange", 55.0), ("yellow", 85.0), ("green", 145.0), ("teal", 195.0), ("blue", 255.0), ("purple", 305.0), ("pink", 350.0)];
    if let Some(tip) = crate::palette::from_hex(palette["tip"].as_str().unwrap_or("")) {
        let gap = |hue: f64| {
            let gap = (hue - tip.h).abs() % 360.0;
            gap.min(360.0 - gap)
        };
        let closest = accents.iter().min_by(|a, b| gap(a.1).total_cmp(&gap(b.1))).map(|a| a.0).unwrap_or("slate");
        set("accent-color", if tip.c < 0.03 { "slate" } else { closest });
    }
}

/// Is our line already in the app's config?
fn connected(app: &Value) -> bool {
    let steps = app["connect"].as_array().cloned().unwrap_or_default();
    !steps.is_empty()
        && steps.iter().all(|step| {
            let text = fs::read_to_string(util::expand(step["file"].as_str().unwrap_or(""))).unwrap_or_default();
            let line = real_line(step);
            text.lines().any(|other| other.trim() == line)
        })
}

fn real_line(step: &Value) -> String {
    step["line"].as_str().unwrap_or("").replace("$HOME", &waxwing_proto::home().to_string_lossy())
}

/// What the App colours page shows.
pub fn list(enabled: &[String]) -> Value {
    let all: Vec<Value> = apps()
        .iter()
        .map(|app| {
            json!({
                "id": app["id"],
                "name": app["name"],
                "note": app["note"],
                "on": enabled.iter().any(|name| app["id"] == name.as_str()),
                "can_connect": app["connect"].is_array(),
                "connected": connected(app),
            })
        })
        .collect();
    Value::Array(all)
}

/// Adds our line to an app's own config. Keeps a copy of the old file.
pub fn connect(id: &str) -> Result<String, String> {
    let app = apps().into_iter().find(|app| app["id"] == id).ok_or("I don't know that app.")?;
    for step in app["connect"].as_array().cloned().unwrap_or_default() {
        let path = util::expand(step["file"].as_str().unwrap_or(""));
        let line = real_line(&step);
        let text = fs::read_to_string(&path).unwrap_or_default();
        if text.lines().any(|other| other.trim() == line) {
            continue;
        }
        for word in step["unless"].as_array().cloned().unwrap_or_default() {
            if text.contains(word.as_str().unwrap_or("\0")) {
                return Err(format!("{} already has its own setup for this. Add this line yourself:\n{line}", path.display()));
            }
        }
        if path.exists() {
            fs::copy(&path, path.with_extension("before-waxwing")).ok();
        }
        util::write_atomic(&path, insert(&text, &line, &step).as_bytes())?;
    }
    Ok(app["note"].as_str().unwrap_or("Connected.").to_string())
}

/// Puts a line in a settings file, in the right section.
pub fn insert(text: &str, line: &str, step: &Value) -> String {
    let mut lines: Vec<String> = text.lines().map(String::from).collect();
    // Swap out a line that's already setting this, like color_theme = "Default".
    if let Some(start) = step["set"].as_str() {
        let name = start.trim_end_matches('=');
        let same = |other: &String| other.split('=').next().is_some_and(|key| key.trim() == name);
        if let Some(place) = lines.iter().position(same) {
            lines[place] = line.to_string();
            return lines.join("\n") + "\n";
        }
    }
    if let Some(section) = step["section"].as_str() {
        match lines.iter().position(|other| other.trim() == section) {
            Some(place) => lines.insert(place + 1, line.to_string()),
            None => lines.extend([section.to_string(), line.to_string()]),
        }
    } else if step["end"] == true {
        lines.push(line.to_string());
    } else {
        // Most programs want includes at the very top.
        lines.insert(0, line.to_string());
    }
    lines.join("\n") + "\n"
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn filling_in_colours() {
        let palette = json!({ "tip": "#c8515f", "terminal": ["#010203"] });
        assert_eq!(fill("a={{tip}} b={{tip.bare}} c={{tip.rgb}} d={{t0}} e={{tip.argb}}", &palette), "a=#c8515f b=c8515f c=200,81,95 d=#010203 e=#ffc8515f");
        assert_eq!(fill("no colours { here }", &palette), "no colours { here }");
    }

    #[test]
    fn every_template_only_uses_real_colours() {
        let folder = format!("{}/../../data/templates", env!("CARGO_MANIFEST_DIR"));
        let options = crate::palette::Options { dark: true, strength: 0.6, high_contrast: false };
        let palette = crate::palette::from_color("#c8515f", &options).unwrap();
        for file in fs::read_dir(folder).unwrap().flatten() {
            let text = fs::read_to_string(file.path()).unwrap();
            // Unknown names come out as this grey, so there shouldn't be any.
            let done = fill(&text, &palette);
            assert!(!done.contains("#808080") && !done.contains("=808080"), "{:?}", file.path());
        }
    }

    #[test]
    fn lines_go_in_the_right_place() {
        let top = insert("font=mono\n[colors]\n", "include=x", &json!({}));
        assert_eq!(top, "include=x\nfont=mono\n[colors]\n");
        let swap = insert("a = 1\ncolor_theme = \"Default\"\n", "color_theme = \"waxwing\"", &json!({ "set": "color_theme" }));
        assert_eq!(swap, "a = 1\ncolor_theme = \"waxwing\"\n");
        let section = insert("[Fonts]\nx=1\n[Appearance]\nstyle=Fusion\n", "custom_palette=true", &json!({ "section": "[Appearance]", "set": "custom_palette=" }));
        assert_eq!(section, "[Fonts]\nx=1\n[Appearance]\ncustom_palette=true\nstyle=Fusion\n");
    }
}
