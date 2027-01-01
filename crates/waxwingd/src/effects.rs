//! The animations for windows opening and closing. They're small programs for
//! the graphics card, in data/effects/. niri runs them.

use crate::settings::Settings;
use serde_json::Value;

const COMMON: &str = include_str!("../../../data/effects/common.glsl");
const ALL: [(&str, &str); 9] = [
    ("grow", include_str!("../../../data/effects/grow.glsl")),
    ("pop", include_str!("../../../data/effects/pop.glsl")),
    ("feather", include_str!("../../../data/effects/feather.glsl")),
    ("wax", include_str!("../../../data/effects/wax.glsl")),
    ("flame", include_str!("../../../data/effects/flame.glsl")),
    ("ripple", include_str!("../../../data/effects/ripple.glsl")),
    ("tiles", include_str!("../../../data/effects/tiles.glsl")),
    ("curtain", include_str!("../../../data/effects/curtain.glsl")),
    ("swirl", include_str!("../../../data/effects/swirl.glsl")),
];

/// What the effects call things, in niri's own words.
const NIRI_WORDS: &str = "#define SEED niri_random_seed
vec2 to_picture(vec2 at) { return (niri_geo_to_tex * vec3(at, 1.0)).st; }
vec4 picture(vec2 spot) { return texture2D(niri_tex, spot); }
";

/// "#ff8000" becomes "vec3(1.000, 0.502, 0.000)".
fn colour(hex: &str) -> String {
    let part = |from: usize| hex.get(from..from + 2).and_then(|two| u8::from_str_radix(two, 16).ok()).unwrap_or(128) as f64 / 255.0;
    format!("vec3({:.3}, {:.3}, {:.3})", part(1), part(3), part(5))
}

/// Comments and empty lines would only make niri's config longer.
fn short(code: &str) -> String {
    let lines = code.lines().map(|line| line.split("//").next().unwrap_or("").trim_end());
    lines.filter(|line| !line.is_empty()).collect::<Vec<_>>().join("\n") + "\n"
}

/// The first line of an effect says how many milliseconds it takes.
fn time(code: &str, word: &str) -> u32 {
    let line = code.lines().next().unwrap_or("");
    let number = line.split(&format!("{word}=")).nth(1).and_then(|rest| rest.split_whitespace().next());
    number.and_then(|text| text.parse().ok()).unwrap_or(250)
}

/// "hour" picks a new one every hour if you chose "Surprise me".
fn find(name: &str, hour: usize) -> &'static str {
    let place = ALL.iter().position(|(other, _)| *other == name).unwrap_or(hour % ALL.len());
    ALL[place].1
}

/// Both animations as niri config.
pub fn kdl(settings: &Settings, colours: &Value, hour: usize) -> String {
    let motion = settings.text("look.motion");
    if motion == "off" || motion == "reduced" {
        return String::new();
    }
    let get = |name: &str| colour(colours[name].as_str().unwrap_or("#808080"));
    let mut out = String::from("animations {\n");
    for (word, key, step) in [("open", "windows.open_effect", 0), ("close", "windows.close_effect", 4)] {
        let code = find(&settings.text(key), hour + step);
        let opening = word == "open";
        let progress = if opening { "niri_clamped_progress" } else { "1.0 - niri_clamped_progress" };
        out.push_str(&format!(
            "    window-{word} {{\n        duration-ms {}\n        curve \"linear\"\n        custom-shader r#\"\n{NIRI_WORDS}#define OPENING {}\n#define WAX {}\n#define GLOW {}\n{}{}vec4 {word}_color(vec3 at, vec3 size) {{ return effect(at.xy, size.xy, {progress}); }}\n\"#\n    }}\n",
            time(code, word),
            if opening { "1.0" } else { "0.0" },
            get("tip"),
            get("tail"),
            short(COMMON),
            short(code),
        ));
    }
    out.push_str("}\n");
    out
}

/// True if one of them changes every hour.
pub fn is_random(settings: &Settings) -> bool {
    settings.text("windows.open_effect") == "random" || settings.text("windows.close_effect") == "random"
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn every_effect_is_complete() {
        for (name, code) in ALL {
            assert!(code.contains("vec4 effect(vec2 at, vec2 size, float t)"), "{name}");
            assert!(time(code, "open") >= 100 && time(code, "close") >= 100, "{name}");
            // This would end the text in niri's config too early.
            assert!(!code.contains("\"#"), "{name}");
        }
    }

    #[test]
    fn colours_become_numbers() {
        assert_eq!(colour("#ff8000"), "vec3(1.000, 0.502, 0.000)");
        assert_eq!(colour("oops"), "vec3(0.502, 0.502, 0.502)");
    }
}
