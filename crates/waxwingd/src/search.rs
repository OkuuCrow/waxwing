//! The parts of the launcher that aren't apps: maths, units, files, emoji
//! and SSH computers. The shell looks up apps by itself.

use crate::util;
use serde_json::{json, Value};
use std::collections::VecDeque;
use std::fs;
use std::time::{Duration, Instant};

const EMOJI: &str = include_str!("../../../data/emoji.tsv");

// --------------------------------------------------------------------- maths

/// A small calculator. It reads the text one letter at a time.
/// Order: plus and minus last, then times and divide, then powers, then numbers.
struct Maths<'a> {
    letters: std::iter::Peekable<std::str::Chars<'a>>,
}

impl Maths<'_> {
    fn next_is(&mut self, options: &str) -> Option<char> {
        while self.letters.peek().is_some_and(|c| c.is_whitespace()) {
            self.letters.next();
        }
        let letter = *self.letters.peek()?;
        if options.contains(letter) {
            self.letters.next();
            return Some(letter);
        }
        None
    }

    fn sum(&mut self) -> Option<f64> {
        let mut total = self.product()?;
        while let Some(sign) = self.next_is("+-") {
            let next = self.product()?;
            total = if sign == '+' { total + next } else { total - next };
        }
        Some(total)
    }

    fn product(&mut self) -> Option<f64> {
        let mut total = self.power()?;
        loop {
            if let Some(sign) = self.next_is("*/×÷%") {
                // "20%" at the end means a percent. "20 % 6" is the remainder.
                if sign == '%' {
                    let Some(next) = self.power() else {
                        total /= 100.0;
                        continue;
                    };
                    total %= next;
                    continue;
                }
                let next = self.power()?;
                total = if sign == '*' || sign == '×' { total * next } else { total / next };
            } else {
                return Some(total);
            }
        }
    }

    fn power(&mut self) -> Option<f64> {
        if self.next_is("-").is_some() {
            return self.power().map(|value| -value);
        }
        let base = self.value()?;
        if self.next_is("^").is_some() {
            return Some(base.powf(self.power()?));
        }
        Some(base)
    }

    fn value(&mut self) -> Option<f64> {
        if self.next_is("(").is_some() {
            let inside = self.sum()?;
            self.next_is(")")?;
            return Some(inside);
        }
        let mut word = String::new();
        while let Some(letter) = self.letters.peek() {
            let number = letter.is_ascii_digit() || *letter == '.';
            let name = letter.is_ascii_alphabetic();
            let same_kind = word.is_empty() || word.chars().next().is_some_and(|c| c.is_ascii_alphabetic()) == name;
            if (number || name) && same_kind {
                word.push(*letter);
                self.letters.next();
            } else if *letter == ',' && !word.is_empty() {
                self.letters.next(); // 1,000 is the same as 1000
            } else {
                break;
            }
        }
        if let Ok(number) = word.parse::<f64>() {
            return Some(number);
        }
        match word.to_lowercase().as_str() {
            "pi" => return Some(std::f64::consts::PI),
            "e" => return Some(std::f64::consts::E),
            _ => {}
        }
        self.next_is("(")?;
        let inside = self.sum()?;
        self.next_is(")")?;
        match word.to_lowercase().as_str() {
            "sqrt" => Some(inside.sqrt()),
            "sin" => Some(inside.to_radians().sin()),
            "cos" => Some(inside.to_radians().cos()),
            "tan" => Some(inside.to_radians().tan()),
            "log" => Some(inside.log10()),
            "ln" => Some(inside.ln()),
            "abs" => Some(inside.abs()),
            "round" => Some(inside.round()),
            _ => None,
        }
    }
}

pub fn calculate(text: &str) -> Option<f64> {
    let mut maths = Maths { letters: text.chars().peekable() };
    let answer = maths.sum()?;
    // If there's anything left over, it wasn't really maths.
    let rest: String = maths.letters.collect();
    if rest.trim().is_empty() && answer.is_finite() { Some(answer) } else { None }
}

fn tidy_number(value: f64) -> String {
    if value != 0.0 && (value.abs() >= 1e15 || value.abs() < 1e-6) {
        return format!("{value:.6e}");
    }
    let text = format!("{value:.8}");
    text.trim_end_matches('0').trim_end_matches('.').to_string()
}

// --------------------------------------------------------------------- units

/// Name, kind, and how many of the base unit it's worth.
const UNITS: &[(&str, &str, f64)] = &[
    ("mm", "length", 0.001), ("cm", "length", 0.01), ("m", "length", 1.0), ("km", "length", 1000.0),
    ("in", "length", 0.0254), ("inch", "length", 0.0254), ("inches", "length", 0.0254), ("ft", "length", 0.3048), ("feet", "length", 0.3048),
    ("yd", "length", 0.9144), ("mi", "length", 1609.344), ("mile", "length", 1609.344), ("miles", "length", 1609.344),
    ("mg", "weight", 0.000001), ("g", "weight", 0.001), ("kg", "weight", 1.0), ("t", "weight", 1000.0),
    ("oz", "weight", 0.028349523125), ("lb", "weight", 0.45359237), ("lbs", "weight", 0.45359237), ("st", "weight", 6.35029318),
    ("ml", "volume", 0.001), ("l", "volume", 1.0), ("litres", "volume", 1.0), ("gal", "volume", 3.785411784), ("cup", "volume", 0.2365882365),
    ("cups", "volume", 0.2365882365), ("tbsp", "volume", 0.01478676478125), ("tsp", "volume", 0.00492892159375), ("pint", "volume", 0.473176473), ("floz", "volume", 0.0295735295625),
    ("b", "data", 1.0), ("kb", "data", 1e3), ("mb", "data", 1e6), ("gb", "data", 1e9), ("tb", "data", 1e12),
    ("kib", "data", 1024.0), ("mib", "data", 1048576.0), ("gib", "data", 1073741824.0), ("tib", "data", 1099511627776.0),
    ("s", "time", 1.0), ("sec", "time", 1.0), ("min", "time", 60.0), ("minutes", "time", 60.0), ("h", "time", 3600.0), ("hours", "time", 3600.0), ("days", "time", 86400.0), ("weeks", "time", 604800.0),
    ("km/h", "speed", 0.2777777777777778), ("kmh", "speed", 0.2777777777777778), ("mph", "speed", 0.44704), ("m/s", "speed", 1.0), ("knots", "speed", 0.5144444444444445),
    ("c", "temperature", 0.0), ("f", "temperature", 0.0), ("k", "temperature", 0.0),
];

/// "5 miles in km" or "72f to c"
pub fn convert(text: &str) -> Option<String> {
    let lower = text.to_lowercase().replace('°', "");
    let (left, to) = lower.rsplit_once(" in ").or(lower.rsplit_once(" to ")).or(lower.rsplit_once(" as "))?;
    let to = to.trim();
    let left = left.trim();
    let split = left.rfind(|c: char| c.is_ascii_digit() || c == ')' || c == '.')? + 1;
    let (amount, from) = (calculate(&left[..split])?, left[split..].trim());
    let find = |name: &str| UNITS.iter().find(|unit| unit.0 == name);
    let (from, to) = (find(from)?, find(to)?);
    if from.1 != to.1 {
        return None;
    }
    let answer = if from.1 == "temperature" {
        let celsius = match from.0 {
            "f" => (amount - 32.0) / 1.8,
            "k" => amount - 273.15,
            _ => amount,
        };
        match to.0 {
            "f" => celsius * 1.8 + 32.0,
            "k" => celsius + 273.15,
            _ => celsius,
        }
    } else {
        amount * from.2 / to.2
    };
    let rounded = if answer.abs() >= 1.0 { (answer * 10000.0).round() / 10000.0 } else { answer };
    let shown = if from.1 == "temperature" { format!("°{}", to.0.to_uppercase()) } else { to.0.to_string() };
    Some(format!("{} {shown}", tidy_number(rounded)))
}

// --------------------------------------------------------------------- files

/// Scores how well some text matches. Bigger is better, 0 is no match.
pub fn score(name: &str, wanted: &str) -> i32 {
    let (name, wanted) = (name.to_lowercase(), wanted.to_lowercase());
    if wanted.is_empty() {
        return 0;
    }
    if name == wanted {
        return 100;
    }
    if name.starts_with(&wanted) {
        return 80;
    }
    // The start of a word, like "report" in "final-report.pdf"
    if name.split(|c: char| !c.is_alphanumeric()).any(|word| word.starts_with(&wanted)) {
        return 60;
    }
    if name.contains(&wanted) {
        return 40;
    }
    // Every typed word is in there somewhere.
    if wanted.contains(' ') && wanted.split_whitespace().all(|word| name.contains(word)) {
        return 30;
    }
    0
}

/// Looks through folders, closest ones first, and stops when time's up.
pub fn files(folders: &[String], wanted: &str, limit: usize) -> Vec<Value> {
    if wanted.chars().count() < 3 {
        return Vec::new();
    }
    let started = Instant::now();
    let skip = ["node_modules", "target", "__pycache__", "build", "dist", "venv"];
    let mut waiting: VecDeque<(std::path::PathBuf, usize)> = folders.iter().map(|folder| (util::expand(folder), 0)).collect();
    let mut found: Vec<(i32, Value)> = Vec::new();
    while let Some((folder, depth)) = waiting.pop_front() {
        if started.elapsed() > Duration::from_millis(250) {
            break;
        }
        for entry in fs::read_dir(&folder).into_iter().flatten().flatten() {
            let name = entry.file_name().to_string_lossy().to_string();
            if name.starts_with('.') || skip.contains(&name.as_str()) {
                continue;
            }
            // file_type doesn't follow links, so loops can't trap us.
            let is_folder = entry.file_type().is_ok_and(|kind| kind.is_dir());
            let points = score(&name, wanted);
            if points > 0 {
                let place = folder.to_string_lossy().replace(&*waxwing_proto::home().to_string_lossy(), "~");
                let item = json!({ "kind": "file", "name": name, "place": place, "path": entry.path().to_string_lossy(), "folder": is_folder });
                found.push((points - depth as i32, item));
            }
            if is_folder && depth < 7 {
                waiting.push_back((entry.path(), depth + 1));
            }
        }
    }
    found.sort_by_key(|(points, _)| -points);
    found.into_iter().take(limit).map(|(_, item)| item).collect()
}

// ------------------------------------------------------------- everything else

pub fn emoji(wanted: &str, limit: usize) -> Vec<Value> {
    let mut found: Vec<(i32, Value)> = EMOJI
        .lines()
        .filter_map(|line| {
            let (picture, name) = line.split_once('\t')?;
            let points = if wanted.is_empty() { 1 } else { score(name, wanted) };
            (points > 0).then(|| (points, json!({ "kind": "emoji", "text": picture, "name": name })))
        })
        .collect();
    found.sort_by_key(|(points, _)| -points);
    found.into_iter().take(limit).map(|(_, item)| item).collect()
}

/// Computer names from ~/.ssh/config.
pub fn ssh(wanted: &str) -> Vec<Value> {
    let text = fs::read_to_string(waxwing_proto::home().join(".ssh/config")).unwrap_or_default();
    let mut found = Vec::new();
    for line in text.lines() {
        let line = line.trim();
        let Some(names) = line.strip_prefix("Host ").or(line.strip_prefix("host ")) else { continue };
        for name in names.split_whitespace().filter(|name| !name.contains(['*', '?', '!'])) {
            if score(name, wanted) > 0 {
                found.push(json!({ "kind": "ssh", "name": name }));
            }
        }
    }
    found
}

/// The quick answers: maths and units.
pub fn answer(text: &str) -> Option<Value> {
    if let Some(result) = convert(text) {
        return Some(json!({ "kind": "answer", "text": result, "from": text }));
    }
    // A plain number isn't a question.
    let has_sign = text.contains(['+', '-', '*', '/', '^', '%', '×', '÷', '(']);
    if !has_sign || !text.contains(|c: char| c.is_ascii_digit()) {
        return None;
    }
    calculate(text).map(|value| json!({ "kind": "answer", "text": tidy_number(value), "from": text }))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn maths() {
        for (text, answer) in [("2+2*3", 8.0), ("(1+2)*3", 9.0), ("2^3^2", 512.0), ("-4^2", -16.0), ("10/4", 2.5), ("1,000 * 2", 2000.0), ("20%", 0.2), ("20 % 6", 2.0), ("sqrt(16)+pi*0", 4.0), ("50*20%", 10.0)] {
            assert_eq!(calculate(text), Some(answer), "{text}");
        }
        for text in ["hello", "2+", "1/0", "3 apples", "", "((2)"] {
            assert_eq!(calculate(text), None, "{text}");
        }
        assert!(answer("2026-12").is_some());
        assert!(answer("42").is_none() && answer("wi-fi").is_none());
    }

    #[test]
    fn units() {
        assert_eq!(convert("5 miles in km").unwrap(), "8.0467 km");
        assert_eq!(convert("72f to c").unwrap(), "22.2222 °C");
        assert_eq!(convert("1gib in mb").unwrap(), "1073.7418 mb");
        assert_eq!(convert("(2+3) ft in in").unwrap(), "60 in");
        assert_eq!(convert("5 kg in km"), None);
        assert_eq!(convert("log in to site"), None);
    }

    #[test]
    fn finding_files_and_emoji() {
        assert!(score("final-report.pdf", "report") > score("unreported.txt", "report"));
        assert_eq!(score("cat", "dog"), 0);
        let folder = std::env::temp_dir().join(format!("waxwing-find-{}", std::process::id()));
        fs::create_dir_all(folder.join("a/b/.hidden")).unwrap();
        fs::write(folder.join("a/b/holiday plan.txt"), "").unwrap();
        fs::write(folder.join("a/b/.hidden/holiday secret.txt"), "").unwrap();
        let found = files(&[folder.to_string_lossy().to_string()], "holiday", 5);
        assert_eq!(found.len(), 1);
        assert!(emoji("candle", 3)[0]["text"] == "🕯️" || emoji("candle", 3)[0]["text"] == "🕯");
    }
}
