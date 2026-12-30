//! Writes the doctor's results to a file you can post in public.
//! Your name, computer name, home folder and Wi-Fi names are taken out.

use crate::process::{log_file, output_of};
use std::fs;
use std::path::Path;

/// Words to take out, and what to write there instead.
fn private_words() -> Vec<(String, &'static str)> {
    let mut words = vec![(waxwing_proto::home().to_string_lossy().to_string(), "~")];

    let user = output_of("id", &["-un"]).or(std::env::var("USER").ok()).unwrap_or_default();
    words.push((user.trim().to_string(), "[user]"));

    let host = fs::read_to_string("/proc/sys/kernel/hostname").unwrap_or_default();
    words.push((host.trim().to_string(), "[computer]"));
    // The first part of name.example.com gives it away too.
    words.push((host.trim().split('.').next().unwrap_or("").to_string(), "[computer]"));

    // Saved networks, then the ones nearby.
    let saved = output_of("nmcli", &["-t", "-f", "TYPE,NAME", "connection", "show"]).unwrap_or_default();
    let nearby = output_of("nmcli", &["-t", "-f", "SSID", "device", "wifi", "list", "--rescan", "no"]).unwrap_or_default();
    for name in saved.lines().filter_map(|line| line.strip_prefix("802-11-wireless:")).chain(nearby.lines()) {
        // nmcli writes : as \: inside names.
        words.push((name.replace("\\:", ":").replace("\\\\", "\\"), "[wifi]"));
    }
    words
}

/// Swaps out every private word, no matter if it's upper or lower case.
pub fn scrub(text: &str, words: &[(String, &str)]) -> String {
    let mut words: Vec<&(String, &str)> = words.iter().filter(|(word, _)| !word.trim().is_empty() && word != "/" && word != "localhost").collect();
    // Longest first, so /home/sam goes before sam.
    words.sort_by_key(|(word, _)| std::cmp::Reverse(word.len()));

    let mut result = text.to_string();
    for (word, instead) in words {
        result = replace_word(&result, word, instead);
    }
    result
}

/// Like replace(), but only whole words. Without that, someone called "al"
/// would turn "alpine" into "[user]pine".
fn replace_word(text: &str, word: &str, instead: &str) -> String {
    // This keeps every letter the same size, so places match in both.
    let small_text = text.to_ascii_lowercase();
    let small_word = word.to_ascii_lowercase();
    let mut result = String::new();
    let mut done = 0;
    for (start, _) in small_text.match_indices(&small_word) {
        let end = start + small_word.len();
        let letter_before = text[..start].chars().next_back().is_some_and(char::is_alphanumeric);
        let letter_after = text[end..].chars().next().is_some_and(char::is_alphanumeric);
        let starts_with_letter = word.starts_with(char::is_alphanumeric);
        if (letter_before && starts_with_letter) || letter_after {
            continue;
        }
        result.push_str(&text[done..start]);
        result.push_str(instead);
        done = end;
    }
    result.push_str(&text[done..]);
    result
}

fn last_lines(name: &str) -> String {
    let text = fs::read_to_string(log_file(name)).unwrap_or_default();
    let lines: Vec<&str> = text.lines().collect();
    lines[lines.len().saturating_sub(40)..].join("\n")
}

pub fn save(path: &Path, distro: &str, checks: &str) -> Result<(), String> {
    let kernel = fs::read_to_string("/proc/sys/kernel/osrelease").unwrap_or_default();
    let mut text = format!("Waxwing {}\nSystem: {distro}\nKernel: {}\n\n{checks}", env!("CARGO_PKG_VERSION"), kernel.trim());
    for name in ["waxwingd", "shell", "lock"] {
        let lines = last_lines(name);
        if !lines.is_empty() {
            text += &format!("\nEnd of {name}.log:\n{lines}\n");
        }
    }
    fs::write(path, scrub(&text, &private_words())).map_err(|e| format!("Couldn't write {}: {e}", path.display()))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn words() -> Vec<(String, &'static str)> {
        vec![
            ("sam".to_string(), "[user]"),
            ("/home/sam".to_string(), "~"),
            ("omen".to_string(), "[computer]"),
            ("Our Wi-Fi: 5G".to_string(), "[wifi]"),
            (String::new(), "[wifi]"),
        ]
    }

    #[test]
    fn private_things_are_gone() {
        let text = "/home/sam/.config by Sam on OMEN.local, joined Our Wi-Fi: 5G, file:///home/sam";
        assert_eq!(scrub(text, &words()), "~/.config by [user] on [computer].local, joined [wifi], file://~");
    }

    #[test]
    fn parts_of_other_words_stay() {
        assert_eq!(scrub("same sample, women, moment", &words()), "same sample, women, moment");
        assert_eq!(scrub("sam_1 sam-2", &words()), "[user]_1 [user]-2");
    }

    #[test]
    fn other_alphabets_dont_break_it() {
        let words = vec![("카페".to_string(), "[wifi]"), ("É".to_string(), "[user]")];
        assert_eq!(scrub("on 카페 now, É too", &words), "on [wifi] now, [user] too");
    }
}
