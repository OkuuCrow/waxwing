//! Writes the niri config files in ~/.config/waxwing/niri/generated/.
//!
//! Each new file is checked with "niri validate" before it replaces the old
//! one, so a mistake here can't break somebody's session.

use crate::effects;
use crate::settings::Settings;
use crate::util;
use serde_json::Value;
use std::fs;
use std::path::PathBuf;

const BINDS: &str = include_str!("../../../data/binds.kdl");

const MAIN: &str = r#"// Waxwing's niri config.
// Waxwing writes the files in generated/. This file and user.kdl are yours.
include "generated/base.kdl"      // input, layout, animations
include "generated/binds.kdl"     // keyboard shortcuts
include "generated/shortcuts.kdl" // shortcuts you added in Settings
include "generated/palette.kdl"   // colours, rewritten when the wallpaper changes
include "generated/rules.kdl"     // rules made in Settings
include "generated/outputs.kdl"   // monitors set up in Settings
include optional=true "user.kdl"  // last, so it always wins
"#;

const USER: &str = r#"// Your own niri settings. Waxwing never changes this file.
// Anything here wins over Waxwing's settings. For example:
//
// binds {
//     Mod+T { spawn "kitty"; }
// }
"#;

pub fn folder() -> PathBuf {
    waxwing_proto::config_dir().join("niri")
}

/// Text needs quotes, and quotes inside it need a backslash.
fn quote(text: &str) -> String {
    format!("\"{}\"", text.replace('\\', "\\\\").replace('"', "\\\"").replace('\n', " "))
}

/// Numbers in KDL have to look like 1.0 or 1, never 1e-5.
fn number(value: f64) -> String {
    let text = format!("{value:.3}");
    text.trim_end_matches('0').trim_end_matches('.').to_string()
}

pub fn base(settings: &Settings, version: (u32, u32)) -> String {
    let new = version >= (26, 12);
    let has_effects = version >= (26, 4);
    let mut out = String::from("// Made by Waxwing. Changes here get overwritten. Use user.kdl.\n");
    let mut add = |line: &str| {
        out.push_str(line);
        out.push('\n');
    };

    if !settings.flag("windows.titlebars") {
        add("prefer-no-csd");
    }
    add("hotkey-overlay { skip-at-startup; }");
    add("environment { QT_QPA_PLATFORMTHEME \"qt6ct\"; }");

    let cursor = settings.text("look.cursor_theme");
    let theme = if cursor.is_empty() { String::new() } else { format!(" xcursor-theme {};", quote(&cursor)) };
    let typing = if settings.flag("input.hide_typing") { " hide-when-typing;" } else { "" };
    let wait = settings.number("input.hide_seconds");
    let idle = if wait > 0.0 { format!(" hide-after-inactive-ms {};", wait * 1000.0) } else { String::new() };
    add(&format!("cursor {{{theme} xcursor-size {};{typing}{idle} }}", settings.number("look.cursor_size")));

    // ---- Keyboard, mouse and touchpad
    add("input {");
    add("    keyboard {");
    let (layouts, options) = (settings.text("input.layouts"), settings.text("input.options"));
    if !layouts.is_empty() || !options.is_empty() {
        let layout_line = if layouts.is_empty() { String::new() } else { format!(" layout {};", quote(&layouts)) };
        let option_line = if options.is_empty() { String::new() } else { format!(" options {};", quote(&options)) };
        add(&format!("        xkb {{{layout_line}{option_line} }}"));
    }
    add(&format!("        repeat-delay {}", settings.number("input.repeat_delay")));
    add(&format!("        repeat-rate {}", settings.number("input.repeat_rate")));
    if settings.flag("input.numlock") {
        add("        numlock");
    }
    add("    }");
    let speed = number(settings.number("input.pointer_speed"));
    // Each of these is one word in niri's config: there or not there.
    add("    touchpad {");
    for (on, word) in [
        (settings.flag("input.tap"), "tap"),
        (settings.flag("input.natural_scroll"), "natural-scroll"),
        (settings.flag("input.while_typing"), "dwt"),
        (!settings.flag("input.with_mouse"), "disabled-on-external-mouse"),
        (settings.flag("input.left_handed"), "left-handed"),
        (settings.flag("input.middle_click"), "middle-emulation"),
    ] {
        if on {
            add(&format!("        {word}"));
        }
    }
    add(&format!("        drag {}", settings.flag("input.tap_drag")));
    add(&format!("        scroll-method {}", quote(&settings.text("input.touchpad_scroll"))));
    add(&format!("        scroll-factor {}", number(settings.number("input.scroll_speed"))));
    add(&format!("        accel-speed {speed}"));
    add("    }");
    add("    mouse {");
    for (on, word) in [
        (settings.flag("input.mouse_natural"), "natural-scroll"),
        (settings.flag("input.mouse_flat"), "accel-profile \"flat\""),
        (settings.flag("input.left_handed"), "left-handed"),
        (settings.flag("input.middle_click"), "middle-emulation"),
    ] {
        if on {
            add(&format!("        {word}"));
        }
    }
    add(&format!("        accel-speed {speed}"));
    add("    }");
    if settings.flag("windows.focus_follows_mouse") {
        add("    focus-follows-mouse max-scroll-amount=\"0%\"");
    }
    if settings.flag("windows.pointer_follows") {
        add("    warp-mouse-to-focus");
    }
    if settings.flag("windows.back_and_forth") {
        add("    workspace-auto-back-and-forth");
    }
    add("}");
    if !settings.flag("windows.hot_corner") {
        add("gestures { hot-corners { off; }; }");
    }

    // ---- How windows are laid out
    let border = settings.number("windows.border");
    add("layout {");
    add(&format!("    gaps {}", settings.number("windows.gaps")));
    add("    background-color \"transparent\"");
    add(&format!("    center-focused-column {}", quote(&settings.text("windows.center"))));
    add(&format!("    default-column-width {{ proportion {}; }}", number(settings.number("windows.default_width"))));
    add("    preset-column-widths { proportion 0.33333; proportion 0.5; proportion 0.66667; }");
    if settings.flag("windows.center_single") {
        add("    always-center-single-column");
    }
    if settings.flag("windows.empty_above") {
        add("    empty-workspace-above-first");
    }
    let outer = settings.number("windows.outer_gap");
    if outer != 0.0 {
        add(&format!("    struts {{ left {outer}; right {outer}; top {outer}; bottom {outer}; }}"));
    }
    add(&format!("    tab-indicator {{ position {}; hide-when-single-tab; width 4; gap 6; corner-radius 2; }}", quote(&settings.text("windows.tabs_side"))));
    add("    focus-ring { off; }");
    if border > 0.0 {
        add(&format!("    border {{ on; width {border}; }}"));
    } else {
        add("    border { off; }");
    }
    if settings.flag("windows.shadow") {
        let size = settings.number("windows.shadow_size");
        add(&format!("    shadow {{ on; softness {size}; spread {}; offset x=0 y={}; color \"#0006\"; }}", number(size / 8.0), number(size / 4.0)));
    }
    add("}");

    // ---- Movement. How windows open and close is in palette.kdl, because
    // those animations use your colours.
    let motion = settings.text("look.motion");
    if motion == "off" {
        add("animations { off; }");
    } else {
        let speed = settings.number("look.speed").max(0.1) * if motion == "reduced" { 2.0 } else { 1.0 };
        // Less damping means it swings a bit before it stops.
        let playful = motion == "playful";
        let (far, near) = if playful { ("0.78", "0.72") } else { ("1.0", "1.0") };
        add("animations {");
        add(&format!("    slowdown {}", number(1.0 / speed)));
        add(&format!("    workspace-switch {{ spring damping-ratio={far} stiffness={} epsilon=0.0001; }}", if playful { 620 } else { 900 }));
        add(&format!("    horizontal-view-movement {{ spring damping-ratio={far} stiffness={} epsilon=0.0001; }}", if playful { 640 } else { 850 }));
        add(&format!("    window-movement {{ spring damping-ratio={near} stiffness={} epsilon=0.0001; }}", if playful { 600 } else { 850 }));
        add(&format!("    overview-open-close {{ spring damping-ratio={far} stiffness=700 epsilon=0.0001; }}"));
        add("    window-resize { spring damping-ratio=1.0 stiffness=850 epsilon=0.0001; }");
        add("}");
    }

    // ---- Our own surfaces. See their names with: niri msg layers
    add("layer-rule {");
    add("    match namespace=\"^(waxwing-wallpaper|wallpaper|awww-daemon.*|swww-daemon.*)$\"");
    add("    place-within-backdrop true");
    add("}");
    add(&format!("overview {{ zoom {}; workspace-shadow {{ off; }}; }}", number(settings.number("windows.overview_zoom"))));
    if new {
        add("layer-rule {");
        add("    match namespace=\"^waxwing-launcher$\"");
        add("    focus-on-type-in-overview true");
        add("}");
    }
    add("layer-rule {");
    add("    match namespace=\"^waxwing-notifications$\"");
    add("    block-out-from \"screencast\"");
    add("}");
    if has_effects && settings.flag("look.blur") {
        add("blur { passes 3; offset 3; }");
        add("layer-rule {");
        add("    match namespace=\"^waxwing-(bar|panel|launcher|osd)$\"");
        add("    background-effect { blur true; }");
        add("}");
    }

    // ---- Every window
    add("window-rule {");
    add(&format!("    geometry-corner-radius {}", settings.number("windows.radius")));
    add("    clip-to-geometry true");
    add("}");
    add("window-rule {");
    add("    match app-id=r#\"firefox$\"# title=\"^Picture-in-Picture$\"");
    add("    match title=\"^Picture in picture$\"");
    add("    open-floating true");
    add("}");
    add("window-rule {");
    add("    match app-id=\"^waxwing-settings$\"");
    add("    open-floating true");
    add("}");

    let others = settings.number("windows.fade_others");
    if others < 1.0 {
        add("window-rule {");
        add("    match is-focused=false");
        add(&format!("    opacity {}", number(others)));
        add("    draw-border-with-background false");
        add("}");
    }

    if settings.flag("lock.on_lid_close") {
        add("switch-events { lid-close { spawn \"waxwing\" \"lock\"; }; }");
    }
    // Without systemd nothing else starts our programs, so niri does it.
    // It's fine to run this twice.
    add("spawn-at-startup \"waxwing\" \"start\"");
    out
}

pub fn binds(settings: &Settings, version: (u32, u32)) -> String {
    let mut lines: Vec<String> = Vec::new();
    for line in BINDS.lines() {
        // Skip shortcuts this niri version doesn't understand yet.
        let needs_new = line.ends_with("// 26.12") || line.ends_with("// tap-super");
        if needs_new && version < (26, 12) {
            continue;
        }
        if line.ends_with("// tap-super") && !settings.flag("windows.tap_super") {
            continue;
        }
        lines.push(line.to_string());
    }
    lines.join("\n") + "\n"
}

/// The user's own shortcuts from Settings. They get their own file because
/// niri only allows one binds section per file. It's included later, so these win.
pub fn shortcuts(settings: &Settings) -> String {
    let own = settings.get("windows.shortcuts");
    let own = own.as_array().cloned().unwrap_or_default();
    let mut text = String::from("// Your shortcuts from Settings.\nbinds {\n");
    let mut used = Vec::new();
    for shortcut in own {
        let keys = shortcut["keys"].as_str().unwrap_or("").replace(' ', "");
        let command = shortcut["run"].as_str().unwrap_or("");
        // Only letters, numbers, + and _ are allowed in a key name.
        let good = !keys.is_empty() && keys.chars().all(|c| c.is_ascii_alphanumeric() || c == '+' || c == '_');
        if !good || command.is_empty() || used.contains(&keys.to_lowercase()) {
            continue;
        }
        used.push(keys.to_lowercase());
        let title = shortcut["name"].as_str().filter(|name| !name.is_empty()).unwrap_or(command);
        text.push_str(&format!("    {keys} hotkey-overlay-title={} {{ spawn-sh {}; }}\n", quote(title), quote(command)));
    }
    text.push_str("}\n");
    text
}

pub fn palette(settings: &Settings, colours: &Value) -> String {
    let get = |name: &str| colours[name].as_str().unwrap_or("#808080").to_string();
    // The border can fade from the red of a waxwing's wing to its yellow tail.
    let border = if settings.text("windows.border_style") == "two" {
        let angle = settings.number("windows.border_angle");
        format!("active-gradient from=\"{}\" to=\"{}\" angle={angle} relative-to=\"window\" in=\"oklab\"", get("tip"), get("tail"))
    } else {
        String::new()
    };
    let effects = effects::kdl(settings, colours, hour());
    format!(
        r##"// Made by Waxwing from your wallpaper.
layout {{
    border {{
        active-color "{tip}"
        inactive-color "{line}"
        urgent-color "{tail}"
        {border}
    }}
    focus-ring {{ active-color "{tip}"; inactive-color "{line}"; urgent-color "{tail}"; }}
    insert-hint {{ color "{tip}80"; }}
    tab-indicator {{ active-color "{tip}"; inactive-color "{soft}"; urgent-color "{tail}"; }}
}}
overview {{ backdrop-color "{ground}"; }}
recent-windows {{
    highlight {{ active-color "{tip}"; urgent-color "{tail}"; }}
}}
{effects}"##,
        tip = get("tip"),
        line = get("line"),
        tail = get("tail"),
        soft = get("ink_soft"),
        ground = get("ground"),
    )
}

/// Hours since 1970. "Surprise me" uses it to pick another effect each hour.
pub fn hour() -> usize {
    std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|time| time.as_secs() as usize / 3600).unwrap_or(0)
}

/// One rule as KDL text. The Settings app shows this too.
pub fn rule(rule: &Value) -> String {
    let mut out = String::from("window-rule {\n");
    let mut matches = String::new();
    if let Some(app) = rule["app"].as_str().filter(|t| !t.is_empty()) {
        matches.push_str(&format!(" app-id={}", quote(&format!("^{}$", escape_pattern(app)))));
    }
    if let Some(title) = rule["title"].as_str().filter(|t| !t.is_empty()) {
        matches.push_str(&format!(" title={}", quote(&escape_pattern(title))));
    }
    if matches.is_empty() {
        // A rule with no match would hit every window, which nobody wants here.
        return String::new();
    }
    out.push_str(&format!("    match{matches}\n"));

    let yes = |name: &str| rule[name] == true;
    if yes("floating") {
        out.push_str("    open-floating true\n");
    }
    if yes("maximized") {
        out.push_str("    open-maximized true\n");
    }
    if yes("fullscreen") {
        out.push_str("    open-fullscreen true\n");
    }
    if yes("no_focus") {
        out.push_str("    open-focused false\n");
    }
    if yes("private") {
        out.push_str("    block-out-from \"screen-capture\"\n");
    }
    if let Some(width) = rule["width"].as_f64().filter(|w| *w > 0.0 && *w <= 1.0) {
        out.push_str(&format!("    default-column-width {{ proportion {}; }}\n", number(width)));
    }
    if let Some(opacity) = rule["opacity"].as_f64().filter(|o| *o >= 0.1 && *o < 1.0) {
        out.push_str(&format!("    opacity {}\n    draw-border-with-background false\n", number(opacity)));
    }
    if let Some(workspace) = rule["workspace"].as_str().filter(|t| !t.is_empty()) {
        out.push_str(&format!("    open-on-workspace {}\n", quote(workspace)));
    }
    if let Some(monitor) = rule["monitor"].as_str().filter(|t| !t.is_empty()) {
        out.push_str(&format!("    open-on-output {}\n", quote(monitor)));
    }
    out.push_str("}\n");
    out
}

/// Makes special letters like . and + mean themselves in a pattern.
fn escape_pattern(text: &str) -> String {
    let mut out = String::new();
    for letter in text.chars() {
        if r"\.+*?()|[]{}^$".contains(letter) {
            out.push('\\');
        }
        out.push(letter);
    }
    out
}

pub fn rules(settings: &Settings) -> String {
    let mut out = String::from("// Rules made in Settings.\n");
    let all = settings.get("windows.rules");
    let mut named = Vec::new();
    for item in all.as_array().cloned().unwrap_or_default() {
        // niri only opens windows on workspaces that have been declared.
        if let Some(name) = item["workspace"].as_str().filter(|n| !n.is_empty()) {
            if !named.contains(&name.to_string()) && name != "scratchpad" {
                named.push(name.to_string());
                out.push_str(&format!("workspace {}\n", quote(name)));
            }
        }
        out.push_str(&rule(&item));
    }
    out
}

/// One monitor as KDL.
pub fn output(monitor: &Value) -> String {
    let name = monitor["name"].as_str().unwrap_or("");
    let mut out = format!("output {} {{\n", quote(name));
    if monitor["off"] == true {
        out.push_str("    off\n}\n");
        return out;
    }
    if let Some(mode) = monitor["mode"].as_str().filter(|m| !m.is_empty()) {
        out.push_str(&format!("    mode {}\n", quote(mode)));
    }
    if let Some(scale) = monitor["scale"].as_f64() {
        out.push_str(&format!("    scale {}\n", number(scale)));
    }
    if let Some(turn) = monitor["transform"].as_str().filter(|t| !t.is_empty()) {
        out.push_str(&format!("    transform {}\n", quote(turn)));
    }
    if let (Some(x), Some(y)) = (monitor["x"].as_i64(), monitor["y"].as_i64()) {
        out.push_str(&format!("    position x={x} y={y}\n"));
    }
    if monitor["vrr"] == true {
        out.push_str("    variable-refresh-rate on-demand=true\n");
    }
    out.push_str("}\n");
    out
}

/// Picks the saved setup that has exactly the monitors plugged in now.
pub fn outputs(settings: &Settings, connected: &[String]) -> String {
    let mut out = String::from("// Monitors set up in Settings.\n");
    let saved = settings.get("displays.saved");
    let mut connected = connected.to_vec();
    connected.sort();
    for setup in saved.as_array().cloned().unwrap_or_default() {
        let monitors = setup["monitors"].as_array().cloned().unwrap_or_default();
        let mut names: Vec<String> = monitors.iter().filter_map(|m| m["name"].as_str().map(String::from)).collect();
        names.sort();
        if names == connected {
            for monitor in &monitors {
                out.push_str(&output(monitor));
            }
            break;
        }
    }
    out
}

/// Saves files, checks the whole config, and puts the old ones back if niri
/// doesn't like the result.
pub fn save(files: &[(&str, String)]) -> Result<(), String> {
    let folder = folder();
    let generated = folder.join("generated");
    fs::create_dir_all(&generated).map_err(|e| format!("Couldn't make {}: {e}", generated.display()))?;

    // First run: make the main file, and empty ones so the includes work.
    let main = folder.join("config.kdl");
    if !main.exists() {
        util::write_atomic(&main, MAIN.as_bytes())?;
    }
    if !folder.join("user.kdl").exists() {
        util::write_atomic(&folder.join("user.kdl"), USER.as_bytes())?;
    }
    for name in ["base.kdl", "binds.kdl", "shortcuts.kdl", "palette.kdl", "rules.kdl", "outputs.kdl"] {
        if !generated.join(name).exists() {
            fs::write(generated.join(name), "").ok();
        }
    }

    // Skip files that didn't change, so niri doesn't reload for nothing.
    let changed: Vec<&(&str, String)> =
        files.iter().filter(|(name, text)| fs::read_to_string(generated.join(name)).ok().as_ref() != Some(text)).collect();
    if changed.is_empty() {
        return Ok(());
    }

    // Try the new files in a separate folder first.
    if util::has_program("niri") {
        let trial = waxwing_proto::runtime_dir().join("niri-check");
        fs::remove_dir_all(&trial).ok();
        fs::create_dir_all(trial.join("generated")).map_err(|e| e.to_string())?;
        fs::write(trial.join("config.kdl"), MAIN).map_err(|e| e.to_string())?;
        for entry in fs::read_dir(&generated).map_err(|e| e.to_string())?.flatten() {
            fs::copy(entry.path(), trial.join("generated").join(entry.file_name())).ok();
        }
        for (name, text) in &changed {
            fs::write(trial.join("generated").join(name), text).map_err(|e| e.to_string())?;
        }
        let output = std::process::Command::new("niri").arg("validate").arg("-c").arg(trial.join("config.kdl")).output();
        fs::remove_dir_all(&trial).ok();
        if let Ok(output) = output {
            if !output.status.success() {
                let text = String::from_utf8_lossy(&output.stderr);
                util::log(&format!("niri didn't accept the new config:\n{text}"));
                return Err("niri didn't accept that change, so nothing was saved. The log has the details.".into());
            }
        }
    }
    for (name, text) in changed {
        util::write_atomic(&generated.join(name), text.as_bytes())?;
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    use serde_json::json;

    #[test]
    fn quotes_and_patterns_are_safe() {
        assert_eq!(quote("a \"b\" \\ c"), "\"a \\\"b\\\" \\\\ c\"");
        let text = rule(&json!({ "app": "org.kde.dolphin", "floating": true }));
        assert!(text.contains(r#"app-id="^org\\.kde\\.dolphin$""#), "{text}");
    }

    #[test]
    fn a_rule_without_an_app_does_nothing() {
        assert_eq!(rule(&json!({ "floating": true })), "");
    }

    #[test]
    fn old_niri_gets_no_new_features() {
        let settings = Settings::new(PathBuf::from("/none"));
        let old = base(&settings, (26, 4)) + &binds(&settings, (26, 4));
        for word in ["release", "focus-panel", "focus-on-type", "new-workspace"] {
            assert!(!old.contains(word), "{word}");
        }
        assert!(binds(&settings, (26, 12)).contains("release"));
    }

    #[test]
    fn only_the_matching_monitor_setup_is_used() {
        let path = std::env::temp_dir().join(format!("waxwing-outputs-{}.toml", std::process::id()));
        let mut settings = Settings::new(path);
        settings.set("displays.saved", &json!([
            { "monitors": [{ "name": "eDP-1", "scale": 1.5 }] },
            { "monitors": [{ "name": "eDP-1", "off": true }, { "name": "DP-2", "scale": 1.0, "x": 0, "y": 0 }] }
        ])).unwrap();
        let text = outputs(&settings, &["DP-2".into(), "eDP-1".into()]);
        assert!(text.contains("off") && text.contains("DP-2") && !text.contains("1.5"));
    }

    /// Writes the full config and asks the real niri if it's good.
    #[test]
    fn niri_accepts_everything() {
        if !util::has_program("niri") {
            eprintln!("niri isn't installed, skipping");
            return;
        }
        let folder = std::env::temp_dir().join(format!("waxwing-kdl-{}", std::process::id()));
        fs::create_dir_all(folder.join("generated")).unwrap();
        let mut settings = Settings::new(folder.join("settings.toml"));
        for (key, value) in [
            ("look.blur", json!(true)),
            ("windows.shadow", json!(true)),
            ("windows.hot_corner", json!(false)),
            ("windows.focus_follows_mouse", json!(true)),
            ("windows.pointer_follows", json!(true)),
            ("windows.back_and_forth", json!(true)),
            ("windows.empty_above", json!(true)),
            ("windows.outer_gap", json!(-6)),
            ("windows.fade_others", json!(0.85)),
            ("windows.tabs_side", json!("bottom")),
            ("input.with_mouse", json!(false)),
            ("input.left_handed", json!(true)),
            ("input.middle_click", json!(true)),
            ("input.mouse_flat", json!(true)),
            ("input.mouse_natural", json!(true)),
            ("input.touchpad_scroll", json!("edge")),
            ("input.hide_typing", json!(true)),
            ("input.hide_seconds", json!(5)),
            ("look.speed", json!(1.4)),
            ("input.layouts", json!("us,ru")),
            ("look.cursor_theme", json!("Adwaita")),
            ("windows.shortcuts", json!([{ "keys": "Mod+Shift+G", "run": "echo \"hi\"", "name": "Say hi" }])),
            ("windows.rules", json!([{ "app": "a.b+c", "title": "x (1)", "floating": true, "opacity": 0.9, "width": 0.4, "workspace": "chat", "private": true, "monitor": "DP-1" }])),
            ("displays.saved", json!([{ "monitors": [{ "name": "DP-1", "mode": "2560x1440@144.000", "scale": 1.25, "x": 0, "y": -100, "transform": "90", "vrr": true }] }])),
        ] {
            settings.set(key, &value).unwrap();
        }
        fs::write(folder.join("config.kdl"), MAIN).unwrap();
        let colours = crate::palette::from_color("#3080c0", &crate::palette::Options { dark: true, strength: 0.6, high_contrast: false }).unwrap();
        let write = |name: &str, text: String| fs::write(folder.join("generated").join(name), text).unwrap();
        // Write what this niri understands, so older ones can be tested too.
        let version = crate::niri::version();
        write("base.kdl", base(&settings, version));
        write("binds.kdl", binds(&settings, version));
        write("shortcuts.kdl", shortcuts(&settings));
        write("palette.kdl", palette(&settings, &colours));
        write("rules.kdl", rules(&settings));
        write("outputs.kdl", outputs(&settings, &["DP-1".into()]));
        let output = std::process::Command::new("niri").arg("validate").arg("-c").arg(folder.join("config.kdl")).output().unwrap();
        assert!(output.status.success(), "{}", String::from_utf8_lossy(&output.stderr));
    }
}
