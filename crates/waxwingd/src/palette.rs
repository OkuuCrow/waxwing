//! Works out all the colours from a wallpaper.
//!
//! Colours are handled in OKLCH: L is how light, C is how colourful, H is the
//! hue in degrees. It's good for this because changing L doesn't change how
//! the hue looks to people.

use serde_json::{json, Value};
use std::path::Path;

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Lch {
    pub l: f64,
    pub c: f64,
    pub h: f64,
}

/// The candle red from the logo. Used when a picture has no colour in it.
const CANDLE: Lch = Lch { l: 0.6, c: 0.16, h: 18.0 };

// ---------------------------------------------------------------- conversions

fn to_linear(value: f64) -> f64 {
    if value <= 0.04045 { value / 12.92 } else { ((value + 0.055) / 1.055).powf(2.4) }
}

fn from_linear(value: f64) -> f64 {
    if value <= 0.0031308 { value * 12.92 } else { 1.055 * value.powf(1.0 / 2.4) - 0.055 }
}

/// sRGB (0 to 1) to OKLab. The numbers come from Björn Ottosson's OKLab page.
fn rgb_to_lab(rgb: [f64; 3]) -> [f64; 3] {
    let [r, g, b] = rgb.map(to_linear);
    let l = (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b).cbrt();
    let m = (0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b).cbrt();
    let s = (0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b).cbrt();
    [
        0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
        1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
        0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s,
    ]
}

/// OKLCH to linear RGB. Can go outside 0 to 1 if the colour can't be shown.
fn lch_to_linear(color: Lch) -> [f64; 3] {
    let a = color.c * color.h.to_radians().cos();
    let b = color.c * color.h.to_radians().sin();
    let l = (color.l + 0.3963377774 * a + 0.2158037573 * b).powi(3);
    let m = (color.l - 0.1055613458 * a - 0.0638541728 * b).powi(3);
    let s = (color.l - 0.0894841775 * a - 1.2914855480 * b).powi(3);
    [
        4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
        -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
        -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s,
    ]
}

fn lab_to_lch(lab: [f64; 3]) -> Lch {
    let hue = lab[2].atan2(lab[1]).to_degrees().rem_euclid(360.0);
    Lch { l: lab[0], c: (lab[1] * lab[1] + lab[2] * lab[2]).sqrt(), h: hue }
}

/// Lowers the colourfulness until a screen can really show it.
fn fit(mut color: Lch) -> Lch {
    let shows = |c: Lch| lch_to_linear(c).iter().all(|v| *v > -0.0005 && *v < 1.0005);
    while !shows(color) && color.c > 0.0 {
        color.c = (color.c - 0.002).max(0.0);
    }
    color
}

pub fn to_rgb(color: Lch) -> [u8; 3] {
    lch_to_linear(fit(color)).map(|v| (from_linear(v.clamp(0.0, 1.0)) * 255.0).round() as u8)
}

pub fn to_hex(color: Lch) -> String {
    let [r, g, b] = to_rgb(color);
    format!("#{r:02x}{g:02x}{b:02x}")
}

pub fn from_hex(text: &str) -> Option<Lch> {
    let text = text.strip_prefix('#')?;
    if text.len() != 6 {
        return None;
    }
    let part = |start: usize| u8::from_str_radix(text.get(start..start + 2)?, 16).ok().map(|v| v as f64 / 255.0);
    Some(lab_to_lch(rgb_to_lab([part(0)?, part(2)?, part(4)?])))
}

/// How well two colours stand out from each other. 1 is the same, 21 is
/// black on white. This is the WCAG formula.
pub fn contrast(one: Lch, two: Lch) -> f64 {
    let light = |color: Lch| {
        let [r, g, b] = to_rgb(color).map(|v| to_linear(v as f64 / 255.0));
        0.2126 * r + 0.7152 * g + 0.0722 * b
    };
    let (a, b) = (light(one), light(two));
    (a.max(b) + 0.05) / (a.min(b) + 0.05)
}

/// Shortest way around the colour circle, 0 to 180.
fn hue_distance(a: f64, b: f64) -> f64 {
    let gap = (a - b).abs() % 360.0;
    gap.min(360.0 - gap)
}

// ------------------------------------------------- finding colours in a picture

pub struct Cluster {
    pub color: Lch,
    /// How much of the picture it covers, 0 to 1.
    pub share: f64,
}

/// Groups the picture's pixels into 8 main colours (this is called k-means).
pub fn clusters(path: &Path) -> Result<Vec<Cluster>, String> {
    let small = crate::util::small_picture(path, 160, 160)?;
    let pixels: Vec<[f64; 3]> =
        small.pixels().map(|p| rgb_to_lab([p[0] as f64 / 255.0, p[1] as f64 / 255.0, p[2] as f64 / 255.0])).collect();
    Ok(group(&pixels))
}

fn group(pixels: &[[f64; 3]]) -> Vec<Cluster> {
    if pixels.is_empty() {
        return Vec::new();
    }
    let distance = |a: &[f64; 3], b: &[f64; 3]| (0..3).map(|i| (a[i] - b[i]).powi(2)).sum::<f64>();

    // Start with the first pixel, then keep adding the pixel that's furthest
    // from the ones we have. No randomness, so the same picture always gives
    // the same colours.
    let mut centers = vec![pixels[0]];
    while centers.len() < 8 {
        let far = pixels
            .iter()
            .step_by(7)
            .max_by(|a, b| {
                let near = |p: &[f64; 3]| centers.iter().map(|c| distance(p, c)).fold(f64::MAX, f64::min);
                near(a).total_cmp(&near(b))
            })
            .copied()
            .unwrap_or(pixels[0]);
        centers.push(far);
    }

    let mut counts = vec![0usize; centers.len()];
    for _ in 0..14 {
        let mut sums = vec![[0.0; 3]; centers.len()];
        counts = vec![0; centers.len()];
        for pixel in pixels {
            // Find the closest center and add this pixel to its group.
            let mut best = 0;
            for i in 1..centers.len() {
                if distance(pixel, &centers[i]) < distance(pixel, &centers[best]) {
                    best = i;
                }
            }
            counts[best] += 1;
            for i in 0..3 {
                sums[best][i] += pixel[i];
            }
        }
        // Move every center to the middle of its group.
        for i in 0..centers.len() {
            if counts[i] > 0 {
                centers[i] = sums[i].map(|v| v / counts[i] as f64);
            }
        }
    }

    let mut result: Vec<Cluster> = centers
        .iter()
        .zip(&counts)
        .filter(|(_, count)| **count > 0)
        .map(|(center, count)| Cluster { color: lab_to_lch(*center), share: *count as f64 / pixels.len() as f64 })
        .collect();
    result.sort_by(|a, b| b.share.total_cmp(&a.share));
    result
}

/// Picks up to five good accent colours, best first.
pub fn swatches(clusters: &[Cluster]) -> Vec<Lch> {
    let mut useful: Vec<&Cluster> = clusters
        .iter()
        .filter(|cluster| cluster.color.c >= 0.04 && cluster.color.l > 0.25 && cluster.color.l < 0.93)
        .collect();
    // Colourful matters most, but a colour that covers more of the picture gets a boost.
    let score = |cluster: &Cluster| cluster.color.c * (cluster.share + 0.01).powf(0.3);
    useful.sort_by(|a, b| score(b).total_cmp(&score(a)));

    let mut picked: Vec<Lch> = Vec::new();
    for cluster in useful {
        // Skip ones that are nearly the same hue as one we already have.
        if picked.iter().all(|other| hue_distance(other.h, cluster.color.h) > 18.0) {
            picked.push(cluster.color);
        }
    }
    if picked.is_empty() {
        picked.push(CANDLE);
    }
    // Fill up to five by going around the circle from the best one.
    for turn in [70.0, 180.0, 290.0, 140.0] {
        if picked.len() < 5 {
            picked.push(Lch { h: (picked[0].h + turn) % 360.0, ..picked[0] });
        }
    }
    picked.truncate(5);
    picked
}

// ------------------------------------------------------------ building the palette

pub struct Options {
    pub dark: bool,
    pub strength: f64,
    pub high_contrast: bool,
}

/// The whole set of colours, as names and hex codes.
pub fn build(tip: Lch, tail_hue: Option<f64>, neutral: Lch, options: &Options) -> Value {
    let dark = options.dark;
    // Neutrals keep only a hint of the wallpaper's colour.
    let tint = if neutral.c < 0.01 { 0.0 } else { (0.004 + 0.02 * options.strength).min(0.02) };
    let grey = |l: f64, amount: f64| Lch { l, c: tint * amount, h: neutral.h };

    let ground = grey(if dark { 0.21 } else { 0.955 }, 0.7);
    let raised = grey(if dark { 0.30 } else { 0.90 }, 1.0);
    let line = grey(if dark { 0.36 } else { 0.84 }, 1.0);
    let mut ink = grey(if dark { 0.93 } else { 0.25 }, 0.5);
    let mut ink_soft = grey(if dark { 0.75 } else { 0.47 }, 0.8);
    if options.high_contrast {
        ink = grey(if dark { 0.99 } else { 0.12 }, 0.0);
        ink_soft = grey(if dark { 0.88 } else { 0.33 }, 0.4);
    }

    let chroma = 0.04 + 0.15 * options.strength;
    let accent = |h: f64, l: f64| Lch { l, c: chroma, h };
    let tip_l = if dark { tip.l.clamp(0.66, 0.74) } else { tip.l.clamp(0.44, 0.50) };
    let tail_hue = tail_hue.unwrap_or(tip.h + 70.0) % 360.0;

    let ink = reach(ink, ground, 7.0, dark);
    let ink_soft = reach(ink_soft, raised, 4.5, dark);
    let tip = reach(accent(tip.h, tip_l), ground, 3.0, dark);
    let tail = reach(accent(tail_hue, if dark { 0.78 } else { 0.55 }), ground, 3.0, dark);

    // Text on top of the accent: whichever of dark or light reads better.
    let (black, white) = (grey(0.18, 0.5), grey(0.985, 0.2));
    let mut tip = tip;
    let on_tip = if contrast(black, tip) > contrast(white, tip) { black } else { white };
    // Move the accent away from its text if they're too close.
    tip = reach(tip, on_tip, 4.5, on_tip == black);

    // These keep their meaning (green, yellow, red) but lean a little to the tip.
    let status = |hue: f64| {
        let turn = ((tip.h - hue + 540.0) % 360.0) - 180.0;
        let hue = hue + turn.clamp(-12.0, 12.0);
        reach(Lch { l: if dark { 0.74 } else { 0.50 }, c: 0.13, h: hue }, ground, 3.0, dark)
    };

    // The 16 colours terminals use.
    let term = |hue: f64, bright: bool| {
        let l = if dark { if bright { 0.80 } else { 0.70 } } else if bright { 0.46 } else { 0.52 };
        reach(Lch { l, c: 0.06 + 0.09 * options.strength, h: hue }, ground, 4.5, dark)
    };
    let mut terminal = Vec::new();
    for bright in [false, true] {
        terminal.push(to_hex(grey(if dark { if bright { 0.48 } else { 0.30 } } else if bright { 0.55 } else { 0.35 }, 1.0)));
        for hue in [25.0, 145.0, 85.0, 255.0, 330.0, 200.0] {
            terminal.push(to_hex(term(hue, bright)));
        }
        terminal.push(to_hex(grey(if dark { if bright { 0.96 } else { 0.84 } } else if bright { 0.75 } else { 0.68 }, 0.5)));
    }

    json!({
        "mode": if dark { "dark" } else { "light" },
        "ground": to_hex(ground),
        "raised": to_hex(raised),
        "line": to_hex(line),
        "ink": to_hex(ink),
        "ink_soft": to_hex(ink_soft),
        "tip": to_hex(tip),
        "on_tip": to_hex(on_tip),
        "tail": to_hex(tail),
        "good": to_hex(status(150.0)),
        "warn": to_hex(status(80.0)),
        "hot": to_hex(status(27.0)),
        "terminal": terminal,
    })
}

/// Makes a colour lighter (or darker) until it stands out enough.
fn reach(mut color: Lch, against: Lch, wanted: f64, lighter: bool) -> Lch {
    for _ in 0..120 {
        if contrast(color, against) >= wanted {
            break;
        }
        color.l = (color.l + if lighter { 0.008 } else { -0.008 }).clamp(0.0, 1.0);
    }
    color
}

/// Does everything for a wallpaper: palette plus the five swatches.
pub fn from_wallpaper(path: &Path, swatch: usize, options: &Options) -> Result<Value, String> {
    let clusters = clusters(path)?;
    let swatches = swatches(&clusters);
    let tip = swatches[swatch.min(swatches.len() - 1)];
    // The second colour has to be clearly different from the first.
    let tail = swatches.iter().find(|other| hue_distance(other.h, tip.h) >= 50.0).map(|other| other.h);
    let neutral = clusters.first().map(|cluster| cluster.color).unwrap_or(CANDLE);
    let mut palette = build(tip, tail, neutral, options);
    palette["swatches"] = json!(swatches.iter().map(|color| to_hex(*color)).collect::<Vec<_>>());
    Ok(palette)
}

/// Builds from one colour somebody picked by hand.
pub fn from_color(hex: &str, options: &Options) -> Result<Value, String> {
    let color = from_hex(hex).ok_or("That isn't a colour I can read.")?;
    let mut palette = build(color, None, color, options);
    palette["swatches"] = json!([hex]);
    Ok(palette)
}

/// Uses one of the ready-made palettes from data/palettes.json.
pub fn from_ready(ready: &Value) -> Value {
    let dark = ready["mode"] == "dark";
    let color = |name: &str| ready[name].as_str().and_then(from_hex).unwrap_or(CANDLE);
    // Those don't come with 16 terminal colours, so make some that match.
    let options = Options { dark, strength: 0.6, high_contrast: false };
    let mut palette = build(color("tip"), Some(color("tail").h), color("ground"), &options);
    for name in ["ground", "raised", "line", "ink", "ink_soft", "tip", "on_tip", "tail", "good", "warn", "hot"] {
        palette[name] = ready[name].clone();
    }
    palette["swatches"] = json!([ready["tip"]]);
    palette
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn ready_made_palettes_are_readable() {
        let all: Vec<Value> = serde_json::from_str(include_str!("../../../data/palettes.json")).unwrap();
        for ready in all {
            let palette = from_ready(&ready);
            let color = |name: &str| from_hex(palette[name].as_str().unwrap()).unwrap();
            let name = &ready["id"];
            assert!(contrast(color("ink"), color("ground")) >= 7.0, "{name} ink {}", contrast(color("ink"), color("ground")));
            assert!(contrast(color("ink_soft"), color("raised")) >= 4.3, "{name} soft {}", contrast(color("ink_soft"), color("raised")));
            assert!(contrast(color("tip"), color("ground")) >= 3.0, "{name} tip {}", contrast(color("tip"), color("ground")));
            assert!(contrast(color("on_tip"), color("tip")) >= 4.3, "{name} on tip {}", contrast(color("on_tip"), color("tip")));
            assert!(contrast(color("tail"), color("ground")) >= 3.0, "{name} tail {}", contrast(color("tail"), color("ground")));
        }
    }

    /// A tiny random number maker, so the test doesn't need another library.
    struct Random(u64);
    impl Random {
        fn next(&mut self) -> f64 {
            self.0 = self.0.wrapping_mul(6364136223846793005).wrapping_add(1442695040888963407);
            (self.0 >> 33) as f64 / (1u64 << 31) as f64
        }
    }

    fn check_contrast(palette: &Value, note: &str) {
        let color = |name: &str| from_hex(palette[name].as_str().unwrap()).unwrap();
        let ratio = |a: &str, b: &str| contrast(color(a), color(b));
        assert!(ratio("ink", "ground") >= 6.9, "{note}: ink {}", ratio("ink", "ground"));
        assert!(ratio("ink_soft", "raised") >= 4.4, "{note}: soft {}", ratio("ink_soft", "raised"));
        assert!(ratio("tip", "ground") >= 2.95, "{note}: tip {}", ratio("tip", "ground"));
        assert!(ratio("tail", "ground") >= 2.95, "{note}: tail {}", ratio("tail", "ground"));
        assert!(ratio("on_tip", "tip") >= 4.4, "{note}: on tip {}", ratio("on_tip", "tip"));
        assert!(ratio("hot", "ground") >= 2.95, "{note}: hot {}", ratio("hot", "ground"));
    }

    #[test]
    fn two_hundred_random_pictures_are_all_readable() {
        let mut random = Random(42);
        for number in 0..200 {
            // Each made-up picture has a few blobs of random colour.
            let blobs: Vec<[f64; 3]> = (0..5).map(|_| [random.next(), random.next(), random.next()]).collect();
            let pixels: Vec<[f64; 3]> = (0..2000)
                .map(|i| {
                    let blob = blobs[i % blobs.len()];
                    rgb_to_lab(blob.map(|v| (v + random.next() * 0.1 - 0.05).clamp(0.0, 1.0)))
                })
                .collect();
            let clusters = group(&pixels);
            let swatches = swatches(&clusters);
            for dark in [true, false] {
                for strength in [0.0, 0.6, 1.0] {
                    let options = Options { dark, strength, high_contrast: false };
                    let palette = build(swatches[0], Some(swatches[1].h), clusters[0].color, &options);
                    check_contrast(&palette, &format!("picture {number} dark={dark} strength={strength}"));
                }
            }
        }
    }

    #[test]
    fn grey_pictures_use_candle_red_and_stay_grey() {
        let pixels: Vec<[f64; 3]> = (0..3000).map(|i| rgb_to_lab([(i % 256) as f64 / 255.0; 3])).collect();
        let clusters = group(&pixels);
        let swatches = swatches(&clusters);
        assert_eq!(swatches[0], CANDLE);
        let options = Options { dark: true, strength: 0.6, high_contrast: false };
        let palette = build(swatches[0], None, clusters[0].color, &options);
        assert!(from_hex(palette["ground"].as_str().unwrap()).unwrap().c < 0.004);
        check_contrast(&palette, "grey");
    }

    #[test]
    fn same_picture_same_colours() {
        let mut random = Random(7);
        let pixels: Vec<[f64; 3]> = (0..3000).map(|_| rgb_to_lab([random.next(), random.next(), random.next()])).collect();
        let first: Vec<String> = swatches(&group(&pixels)).iter().map(|c| to_hex(*c)).collect();
        let second: Vec<String> = swatches(&group(&pixels)).iter().map(|c| to_hex(*c)).collect();
        assert_eq!(first, second);
    }

    #[test]
    fn hex_goes_there_and_back() {
        for hex in ["#c8515f", "#000000", "#ffffff", "#1b1f21", "#3aa0ff"] {
            assert_eq!(to_hex(from_hex(hex).unwrap()), hex);
        }
        assert!(from_hex("c8515f").is_none() && from_hex("#12").is_none());
    }
}
