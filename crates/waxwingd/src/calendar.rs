//! The calendar: reads .ics files, works out repeating events, understands
//! things like "dentist fri 3pm for 45m", and saves new events.
//!
//! Calendars are folders with one .ics file per event. That's the same
//! layout khal and vdirsyncer use, so they can all share the files.

use crate::util;
use chrono::{Datelike, Duration, Local, NaiveDate, NaiveDateTime, NaiveTime, TimeZone, Timelike, Utc, Weekday};
use chrono_tz::Tz;
use serde_json::{json, Value};
use std::fs;
use std::path::{Path, PathBuf};

#[derive(Clone, Debug)]
pub struct Event {
    pub title: String,
    pub place: String,
    pub notes: String,
    /// Start and end in the user's own time zone.
    pub start: NaiveDateTime,
    pub end: NaiveDateTime,
    pub all_day: bool,
    pub calendar: String,
    pub file: PathBuf,
    /// Feeds from the internet can't be changed.
    pub read_only: bool,
    pub repeats: bool,
}

impl Event {
    pub fn to_json(&self) -> Value {
        json!({
            "title": self.title,
            "place": self.place,
            "notes": self.notes,
            "start": self.start.format("%Y-%m-%dT%H:%M").to_string(),
            "end": self.end.format("%Y-%m-%dT%H:%M").to_string(),
            "all_day": self.all_day,
            "calendar": self.calendar,
            "file": self.file.to_string_lossy(),
            "read_only": self.read_only,
            "repeats": self.repeats,
        })
    }
}

// ------------------------------------------------------------ reading .ics files

struct Line {
    name: String,
    /// Extra bits like TZID=Europe/London
    extras: String,
    value: String,
}

/// Long lines in .ics files are split up, and the rest starts with a space.
/// This puts them back together and cuts each line into its parts.
fn lines(text: &str) -> Vec<Line> {
    let joined = text.replace("\r\n", "\n").replace("\n ", "").replace("\n\t", "");
    let mut result = Vec::new();
    for line in joined.lines() {
        // Find the first : that isn't inside quotes.
        let mut quoted = false;
        let split = line.char_indices().find(|(_, letter)| {
            if *letter == '"' {
                quoted = !quoted;
            }
            *letter == ':' && !quoted
        });
        let Some((place, _)) = split else { continue };
        let (front, value) = (&line[..place], &line[place + 1..]);
        let (name, extras) = front.split_once(';').unwrap_or((front, ""));
        result.push(Line { name: name.to_uppercase(), extras: extras.to_string(), value: value.to_string() });
    }
    result
}

fn unescape(text: &str) -> String {
    text.replace("\\n", "\n").replace("\\N", "\n").replace("\\,", ",").replace("\\;", ";").replace("\\\\", "\\")
}

fn escape(text: &str) -> String {
    text.replace('\\', "\\\\").replace(';', "\\;").replace(',', "\\,").replace('\n', "\\n")
}

/// Finds the time zone in extras like TZID="Europe/London".
fn zone_of(extras: &str) -> Option<Tz> {
    for part in extras.split(';') {
        if let Some(name) = part.strip_prefix("TZID=") {
            let name = name.trim_matches('"');
            // Some programs write /freeassociation.sourceforge.net/Europe/London
            let pieces: Vec<&str> = name.split('/').collect();
            for start in 0..pieces.len() {
                if let Ok(zone) = pieces[start..].join("/").parse::<Tz>() {
                    return Some(zone);
                }
            }
        }
    }
    None
}

fn local_zone() -> Tz {
    let name = std::env::var("TZ")
        .ok()
        .filter(|name| !name.is_empty())
        .or_else(|| {
            // /etc/localtime is a link to something like /usr/share/zoneinfo/Asia/Seoul
            let path = fs::canonicalize("/etc/localtime").ok()?;
            path.to_string_lossy().split_once("zoneinfo/").map(|(_, name)| name.to_string())
        })
        .unwrap_or_default();
    name.trim_start_matches(':').parse().unwrap_or(Tz::UTC)
}

/// A moment as written in the file, before changing it to local time.
#[derive(Clone, Copy)]
struct Moment {
    time: NaiveDateTime,
    zone: Option<Tz>,
    all_day: bool,
}

impl Moment {
    fn local(&self, zone: Tz) -> NaiveDateTime {
        if self.all_day {
            return self.time;
        }
        match self.zone {
            Some(from) => from
                .from_local_datetime(&self.time)
                .earliest()
                .map(|time| time.with_timezone(&zone).naive_local())
                .unwrap_or(self.time),
            // No zone means "whatever time it is where you are".
            None => self.time,
        }
    }
}

fn moment(line: &Line) -> Option<Moment> {
    let value = line.value.trim();
    if value.len() == 8 {
        let date = NaiveDate::parse_from_str(value, "%Y%m%d").ok()?;
        return Some(Moment { time: date.and_time(NaiveTime::MIN), zone: None, all_day: true });
    }
    let time = NaiveDateTime::parse_from_str(value.trim_end_matches('Z'), "%Y%m%dT%H%M%S").ok()?;
    // A Z at the end means UTC.
    let zone = if value.ends_with('Z') { Some(Tz::UTC) } else { zone_of(&line.extras) };
    Some(Moment { time, zone, all_day: false })
}

/// Reads "PT1H30M" or "P1D".
fn length(text: &str) -> Duration {
    let mut total = Duration::zero();
    let mut number = String::new();
    let mut in_time = false;
    for letter in text.chars() {
        let amount = number.parse::<i64>().unwrap_or(0);
        match letter {
            '0'..='9' => {
                number.push(letter);
                continue;
            }
            'T' => in_time = true,
            'W' => total += Duration::weeks(amount),
            'D' => total += Duration::days(amount),
            'H' => total += Duration::hours(amount),
            'M' if in_time => total += Duration::minutes(amount),
            'S' => total += Duration::seconds(amount),
            _ => {}
        }
        number.clear();
    }
    total
}

/// Finds every event in one file that touches the days we want.
fn events_in(text: &str, from: NaiveDate, to: NaiveDate, calendar: &str, file: &Path, read_only: bool, zone: Tz) -> Vec<Event> {
    let mut found = Vec::new();
    let mut current: Option<Vec<Line>> = None;
    let mut depth = 0;
    let mut blocks = Vec::new();
    for line in lines(text) {
        match (line.name.as_str(), line.value.to_uppercase().as_str()) {
            ("BEGIN", "VEVENT") => current = Some(Vec::new()),
            ("END", "VEVENT") => blocks.extend(current.take()),
            // Alarms sit inside events and have their own fields. Skip them.
            ("BEGIN", _) => depth += 1,
            ("END", _) => depth -= 1,
            _ => {
                if let Some(block) = &mut current {
                    if depth <= 1 {
                        block.push(line);
                    }
                }
            }
        }
        if current.is_none() {
            depth = depth.min(1);
        }
    }

    // When one day of a repeating event was moved, the file has a second copy
    // with RECURRENCE-ID saying which day it replaces.
    let field = |block: &Vec<Line>, name: &str| block.iter().find(|line| line.name == name).map(|line| line.value.clone());
    let mut replaced: Vec<(String, NaiveDateTime)> = Vec::new();
    for block in &blocks {
        if let Some(line) = block.iter().find(|line| line.name == "RECURRENCE-ID") {
            if let Some(when) = moment(line) {
                replaced.push((field(block, "UID").unwrap_or_default(), when.local(zone)));
            }
        }
    }

    for block in &blocks {
        let Some(start_line) = block.iter().find(|line| line.name == "DTSTART") else { continue };
        let Some(start) = moment(start_line) else { continue };
        if field(block, "STATUS").as_deref() == Some("CANCELLED") {
            continue;
        }
        let end = block.iter().find(|line| line.name == "DTEND").and_then(moment);
        let lasts = match (end, field(block, "DURATION")) {
            (Some(end), _) => end.local(zone) - start.local(zone),
            (None, Some(text)) => length(&text),
            _ if start.all_day => Duration::days(1),
            _ => Duration::zero(),
        };
        let make = |when: NaiveDateTime, repeats: bool| Event {
            title: unescape(&field(block, "SUMMARY").unwrap_or("Untitled".into())),
            place: unescape(&field(block, "LOCATION").unwrap_or_default()),
            notes: unescape(&field(block, "DESCRIPTION").unwrap_or_default()),
            start: when,
            end: when + lasts,
            all_day: start.all_day,
            calendar: calendar.to_string(),
            file: file.to_path_buf(),
            read_only,
            repeats,
        };
        let wanted = |event: &Event| {
            let last_moment = if event.end > event.start { event.end - Duration::seconds(1) } else { event.end };
            event.start.date() <= to && last_moment.date() >= from
        };

        if let Some(rule) = field(block, "RRULE") {
            let uid = field(block, "UID").unwrap_or_default();
            for when in repeats(start, start_line, &rule, block, from - Duration::days(lasts.num_days() + 2), to, zone) {
                if replaced.iter().any(|(other, day)| *other == uid && *day == when) {
                    continue;
                }
                let event = make(when, true);
                if wanted(&event) {
                    found.push(event);
                }
            }
        } else {
            let event = make(start.local(zone), false);
            if wanted(&event) {
                found.push(event);
            }
        }
    }
    found
}

/// Lets the rrule library work out the dates, because repeating events have
/// a lot of strange cases (last Friday, clocks changing, skipped days).
fn repeats(start: Moment, start_line: &Line, rule: &str, block: &[Line], from: NaiveDate, to: NaiveDate, zone: Tz) -> Vec<NaiveDateTime> {
    // Give it the event's own time zone, so 9:00 stays 9:00 all year.
    let event_zone = start.zone.unwrap_or(if start.all_day { Tz::UTC } else { zone });
    let stamp = |time: NaiveDateTime| {
        if event_zone == Tz::UTC {
            format!(":{}Z", time.format("%Y%m%dT%H%M%S"))
        } else {
            format!(";TZID={}:{}", event_zone.name(), time.format("%Y%m%dT%H%M%S"))
        }
    };
    // UNTIL has to be in UTC. Some files only write a date.
    let rule: Vec<String> = rule
        .split(';')
        .map(|part| match part.strip_prefix("UNTIL=") {
            Some(day) if day.len() == 8 => format!("UNTIL={day}T235959Z"),
            Some(time) if !time.ends_with('Z') => format!("UNTIL={time}Z"),
            _ => part.to_string(),
        })
        .collect();
    let mut text = format!("DTSTART{}\nRRULE:{}", stamp(start.time), rule.join(";"));
    for line in block.iter().filter(|line| line.name == "EXDATE" || line.name == "RDATE") {
        for value in line.value.split(',') {
            let one = Line { name: line.name.clone(), extras: line.extras.clone(), value: value.to_string() };
            if let Some(when) = moment(&one) {
                let time = match when.zone {
                    Some(from) if from != event_zone => {
                        from.from_local_datetime(&when.time).earliest().map(|t| t.with_timezone(&event_zone).naive_local()).unwrap_or(when.time)
                    }
                    _ if when.all_day && !start.all_day => when.time.date().and_time(start.time.time()),
                    _ => when.time,
                };
                text.push_str(&format!("\n{}{}", line.name, stamp(time)));
            }
        }
    }
    let _ = start_line;

    let Ok(set) = text.parse::<rrule::RRuleSet>() else { return Vec::new() };
    let edge = |date: NaiveDate, time: NaiveTime| rrule::Tz::UTC.from_utc_datetime(&date.and_time(time));
    let result = set
        .after(edge(from - Duration::days(1), NaiveTime::MIN))
        .before(edge(to + Duration::days(2), NaiveTime::MIN))
        .all(1000);
    result
        .dates
        .into_iter()
        .map(|date| {
            let there = date.with_timezone(&event_zone).naive_local();
            Moment { time: there, zone: if start.zone.is_some() { Some(event_zone) } else { None }, all_day: start.all_day }.local(zone)
        })
        .collect()
}

pub struct Calendar {
    pub folder: PathBuf,
    pub feeds: PathBuf,
}

impl Calendar {
    /// All events between two days, sorted by time.
    pub fn between(&self, from: NaiveDate, to: NaiveDate) -> Vec<Event> {
        let zone = local_zone();
        let mut events = Vec::new();
        for calendar in folders(&self.folder) {
            let name = read_name(&calendar);
            for file in files(&calendar) {
                let text = fs::read_to_string(&file).unwrap_or_default();
                events.extend(events_in(&text, from, to, &name, &file, false, zone));
            }
        }
        for file in files(&self.feeds) {
            let text = fs::read_to_string(&file).unwrap_or_default();
            let name = lines(&text).into_iter().find(|l| l.name == "X-WR-CALNAME").map(|l| unescape(&l.value));
            let name = name.unwrap_or_else(|| file.file_stem().unwrap_or_default().to_string_lossy().to_string());
            events.extend(events_in(&text, from, to, &name, &file, true, zone));
        }
        // By day first. All-day events come before the ones with a time.
        events.sort_by_key(|event| (event.start.date(), !event.all_day, event.start, event.title.clone()));
        events
    }

    /// Saves a new event as its own file.
    pub fn add(&self, new: &NewEvent) -> Result<PathBuf, String> {
        let calendar = folders(&self.folder).into_iter().next().unwrap_or(self.folder.join("personal"));
        let zone = local_zone();
        let uid = format!("{}-{}@waxwing", util::now(), util::short_hash(format!("{}{:?}", new.title, new.start).as_bytes()));
        let when = |time: NaiveDateTime| {
            if new.all_day {
                format!(";VALUE=DATE:{}", time.format("%Y%m%d"))
            } else if zone == Tz::UTC {
                format!(":{}Z", time.format("%Y%m%dT%H%M%S"))
            } else {
                format!(";TZID={}:{}", zone.name(), time.format("%Y%m%dT%H%M%S"))
            }
        };
        let mut text = String::from("BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//Waxwing//Calendar//EN\r\nBEGIN:VEVENT\r\n");
        text.push_str(&format!("UID:{uid}\r\n"));
        text.push_str(&format!("DTSTAMP:{}\r\n", Utc::now().format("%Y%m%dT%H%M%SZ")));
        text.push_str(&format!("DTSTART{}\r\n", when(new.start)));
        text.push_str(&format!("DTEND{}\r\n", when(new.end)));
        text.push_str(&format!("SUMMARY:{}\r\n", escape(&new.title)));
        if let Some(rule) = &new.repeat {
            text.push_str(&format!("RRULE:{rule}\r\n"));
        }
        text.push_str("END:VEVENT\r\nEND:VCALENDAR\r\n");
        let path = calendar.join(format!("{uid}.ics"));
        util::write_atomic(&path, text.as_bytes())?;
        Ok(path)
    }

    /// Only deletes .ics files that are inside the calendar folder.
    pub fn delete(&self, file: &str) -> Result<(), String> {
        let path = fs::canonicalize(file).map_err(|_| "That event is already gone.")?;
        let folder = fs::canonicalize(&self.folder).map_err(|_| "The calendar folder is missing.")?;
        if !path.starts_with(&folder) || path.extension().is_none_or(|end| end != "ics") {
            return Err("That event can't be deleted from here.".into());
        }
        fs::remove_file(path).map_err(|e| format!("Couldn't delete it: {e}"))
    }
}

fn folders(folder: &Path) -> Vec<PathBuf> {
    let mut found: Vec<PathBuf> =
        fs::read_dir(folder).map(|all| all.flatten().map(|e| e.path()).filter(|p| p.is_dir()).collect()).unwrap_or_default();
    found.sort();
    // A folder with .ics files right inside it is one calendar.
    if found.is_empty() && !files(folder).is_empty() {
        found.push(folder.to_path_buf());
    }
    found
}

fn files(folder: &Path) -> Vec<PathBuf> {
    let mut found: Vec<PathBuf> = fs::read_dir(folder)
        .map(|all| all.flatten().map(|e| e.path()).filter(|p| p.extension().is_some_and(|end| end == "ics")).collect())
        .unwrap_or_default();
    found.sort();
    found
}

/// vdirsyncer saves a nice name in a file called displayname.
fn read_name(folder: &Path) -> String {
    util::read_trim(&folder.join("displayname"))
        .filter(|name| !name.is_empty())
        .unwrap_or_else(|| folder.file_name().unwrap_or_default().to_string_lossy().to_string())
}

// ----------------------------------------------------- understanding typed text

#[derive(Debug, PartialEq)]
pub struct NewEvent {
    pub title: String,
    pub start: NaiveDateTime,
    pub end: NaiveDateTime,
    pub all_day: bool,
    pub repeat: Option<String>,
}

impl NewEvent {
    pub fn to_json(&self) -> Value {
        json!({
            "title": self.title,
            "start": self.start.format("%Y-%m-%dT%H:%M").to_string(),
            "end": self.end.format("%Y-%m-%dT%H:%M").to_string(),
            "all_day": self.all_day,
            "repeat": self.repeat,
        })
    }
}

const MONTHS: [&str; 12] = ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"];
const DAYS: [&str; 7] = ["mon", "tue", "wed", "thu", "fri", "sat", "sun"];

fn day_name(word: &str) -> Option<Weekday> {
    // Needs at least three letters, and has to be the start of the real name.
    let full = ["monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday"];
    let short = ["tues", "weds", "thur", "thurs"];
    let place = DAYS.iter().position(|day| word.starts_with(day))?;
    if word.len() == 3 || full[place].starts_with(word) || short.contains(&word) {
        return Weekday::try_from(place as u8).ok();
    }
    None
}

fn month_name(word: &str) -> Option<u32> {
    let full = ["january", "february", "march", "april", "may", "june", "july", "august", "september", "october", "november", "december"];
    let word = word.trim_end_matches('.');
    if word.len() < 3 {
        return None;
    }
    let place = MONTHS.iter().position(|month| word.starts_with(month))?;
    if full[place].starts_with(word) || word == "sept" { Some(place as u32 + 1) } else { None }
}

/// 3rd -> 3
fn day_number(word: &str) -> Option<u32> {
    let digits = word.trim_end_matches(|c: char| c.is_alphabetic());
    let ending = &word[digits.len()..];
    let number: u32 = digits.parse().ok()?;
    if (1..=31).contains(&number) && ["", "st", "nd", "rd", "th"].contains(&ending) { Some(number) } else { None }
}

/// Reads 3pm, 3:30pm, 15:00 and noon.
fn clock_time(word: &str) -> Option<NaiveTime> {
    if word == "noon" {
        return NaiveTime::from_hms_opt(12, 0, 0);
    }
    if word == "midnight" {
        return Some(NaiveTime::MIN);
    }
    let (body, afternoon) = if let Some(body) = word.strip_suffix("pm") {
        (body, Some(true))
    } else if let Some(body) = word.strip_suffix("am") {
        (body, Some(false))
    } else {
        (word, None)
    };
    let (hour, minute) = match body.split_once(':') {
        Some((hour, minute)) if minute.len() == 2 => (hour.parse::<u32>().ok()?, minute.parse::<u32>().ok()?),
        // A plain number like "3" could be anything, so it needs am or pm.
        None if afternoon.is_some() => (body.parse::<u32>().ok()?, 0),
        _ => return None,
    };
    let hour = match afternoon {
        Some(_) if hour == 0 || hour > 12 => return None,
        Some(true) => hour % 12 + 12,
        Some(false) => hour % 12,
        None => hour,
    };
    NaiveTime::from_hms_opt(hour, minute, 0)
}

/// Reads 45m, 2h, 1h30m or "90 minutes" (as two words).
fn time_length(words: &[&str]) -> Option<(Duration, usize)> {
    let first = words.first()?;
    let digits = first.trim_end_matches(|c: char| c.is_alphabetic());
    if digits.len() == first.len() {
        let amount: f64 = first.parse().ok()?;
        let unit = words.get(1)?;
        let minutes = unit_minutes(unit)? * amount;
        return Some((Duration::minutes(minutes as i64), 2));
    }
    let mut minutes = 0.0;
    let mut rest = *first;
    while !rest.is_empty() {
        let number_end = rest.find(|c: char| c.is_alphabetic())?;
        let amount: f64 = rest[..number_end].parse().ok()?;
        let after = &rest[number_end..];
        let unit_end = after.find(|c: char| c.is_ascii_digit()).unwrap_or(after.len());
        minutes += unit_minutes(&after[..unit_end])? * amount;
        rest = &after[unit_end..];
    }
    Some((Duration::minutes(minutes as i64), 1))
}

fn unit_minutes(unit: &str) -> Option<f64> {
    match unit {
        "m" | "min" | "mins" | "minute" | "minutes" => Some(1.0),
        "h" | "hr" | "hrs" | "hour" | "hours" => Some(60.0),
        "d" | "day" | "days" => Some(1440.0),
        "w" | "week" | "weeks" => Some(10080.0),
        _ => None,
    }
}

fn next_weekday(today: NaiveDate, day: Weekday, skip_today: bool) -> NaiveDate {
    let mut date = if skip_today { today + Duration::days(1) } else { today };
    while date.weekday() != day {
        date += Duration::days(1);
    }
    date
}

/// If that day already went by this year, use next year.
fn coming_date(today: NaiveDate, month: u32, day: u32) -> Option<NaiveDate> {
    // Try a few years, because 29 February isn't in all of them.
    (0..9).filter_map(|add| NaiveDate::from_ymd_opt(today.year() + add, month, day)).find(|date| *date >= today)
}

/// Finds a date at the start of these words. Returns it and how many words it used.
fn read_date(words: &[&str], today: NaiveDate) -> Option<(NaiveDate, usize)> {
    let word = *words.first()?;
    let next = words.get(1).copied().unwrap_or("");
    match word {
        "today" | "tonight" => return Some((today, 1)),
        "tomorrow" | "tmrw" => return Some((today + Duration::days(1), 1)),
        "yesterday" => return Some((today - Duration::days(1), 1)),
        "next" => {
            if let Some(day) = day_name(next) {
                // "next friday" means the one in the week after this one.
                let monday = today - Duration::days(today.weekday().num_days_from_monday() as i64) + Duration::weeks(1);
                return Some((next_weekday(monday, day, false), 2));
            }
            if next == "week" {
                return Some((today + Duration::weeks(1), 2));
            }
            if next == "month" {
                return today.checked_add_months(chrono::Months::new(1)).map(|date| (date, 2));
            }
        }
        "in" => {
            let amount: i64 = if next == "a" || next == "an" { 1 } else { next.parse().ok()? };
            let date = match *words.get(2)? {
                "day" | "days" => today + Duration::days(amount),
                "week" | "weeks" => today + Duration::weeks(amount),
                "month" | "months" => today.checked_add_months(chrono::Months::new(amount.max(0) as u32))?,
                "year" | "years" => today.checked_add_months(chrono::Months::new(amount.max(0) as u32 * 12))?,
                _ => return None,
            };
            return Some((date, 3));
        }
        _ => {}
    }
    if let Some(day) = day_name(word) {
        return Some((next_weekday(today, day, true), 1));
    }
    // "3 mar" or "mar 3", with an optional year after.
    let pair = match (day_number(word), month_name(next)) {
        (Some(day), Some(month)) => Some((month, day)),
        _ => month_name(word).zip(day_number(next)),
    };
    if let Some((month, day)) = pair {
        if let Some(year) = words.get(2).and_then(|w| w.parse::<i32>().ok()).filter(|y| (1900..2200).contains(y)) {
            return NaiveDate::from_ymd_opt(year, month, day).map(|date| (date, 3));
        }
        return coming_date(today, month, day).map(|date| (date, 2));
    }
    if let Ok(date) = NaiveDate::parse_from_str(word, "%Y-%m-%d") {
        return Some((date, 1));
    }
    None
}

/// Turns "dentist fri 3pm for 45m" into an event.
pub fn understand(text: &str, now: NaiveDateTime, chosen_day: Option<NaiveDate>) -> Result<NewEvent, String> {
    let original: Vec<&str> = text.split_whitespace().collect();
    let lower: Vec<String> = original.iter().map(|word| word.to_lowercase().trim_end_matches(',').to_string()).collect();
    let words: Vec<&str> = lower.iter().map(|word| word.as_str()).collect();

    let mut date = None;
    let mut start_time = None;
    let mut end_time = None;
    let mut lasts = None;
    let mut repeat = None;
    let mut title: Vec<&str> = Vec::new();

    let mut i = 0;
    while i < words.len() {
        let rest = &words[i..];
        let next = rest.get(1).copied().unwrap_or("");

        // Every monday, every day, daily
        if rest[0] == "every" || rest[0] == "each" {
            let rule = match next {
                "day" => Some("FREQ=DAILY".to_string()),
                "weekday" => Some("FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR".to_string()),
                "week" => Some("FREQ=WEEKLY".to_string()),
                "month" => Some("FREQ=MONTHLY".to_string()),
                "year" => Some("FREQ=YEARLY".to_string()),
                _ => day_name(next).map(|day| {
                    date.get_or_insert(next_weekday(now.date(), day, false));
                    "FREQ=WEEKLY".to_string()
                }),
            };
            if rule.is_some() {
                repeat = rule;
                i += 2;
                continue;
            }
        }
        if rest[0] == "for" {
            if let Some((time, used)) = time_length(&rest[1..]) {
                lasts = Some(time);
                i += 1 + used;
                continue;
            }
        }
        // 3pm-4pm or 15:00-16:00
        if let Some((from, to)) = rest[0].split_once('-') {
            if let Some(to_time) = clock_time(to) {
                // In "3-4pm" the first number borrows the pm.
                let ending = if to.ends_with("pm") { "pm" } else if to.ends_with("am") { "am" } else { "" };
                if let Some(from_time) = clock_time(from).or(clock_time(&format!("{from}{ending}"))) {
                    start_time = Some(from_time);
                    end_time = Some(to_time);
                    i += 1;
                    continue;
                }
            }
        }
        // "at 3pm", "from 3pm", "until 4pm", or just "3pm"
        let small_word = ["at", "from", "until", "till", "to", "on"].contains(&rest[0]);
        let offset = usize::from(small_word);
        if let Some(time) = rest.get(offset).and_then(|word| clock_time(word)) {
            if ["until", "till", "to"].contains(&rest[0]) {
                end_time = Some(time);
                i += 2;
                continue;
            }
            if start_time.is_none() {
                start_time = Some(time);
                i += 1 + offset;
                continue;
            }
        }
        if date.is_none() {
            if let Some((day, used)) = rest.get(offset..).and_then(|words| read_date(words, now.date())) {
                date = Some(day);
                if rest[offset] == "tonight" && start_time.is_none() {
                    start_time = NaiveTime::from_hms_opt(20, 0, 0);
                }
                i += used + offset;
                continue;
            }
        }
        title.push(original[i]);
        i += 1;
    }

    let title = title.join(" ").trim_matches(|c: char| c == ',' || c.is_whitespace()).to_string();
    if title.is_empty() {
        return Err("Give it a name too, like \"dentist fri 3pm\".".into());
    }

    let mut day = date.or(chosen_day).unwrap_or(now.date());
    let Some(time) = start_time else {
        let start = day.and_time(NaiveTime::MIN);
        let days = lasts.map(|time: Duration| time.num_days().max(1)).unwrap_or(1);
        return Ok(NewEvent { title, start, end: start + Duration::days(days), all_day: true, repeat });
    };
    // "call mum 9am" said in the afternoon means tomorrow.
    if date.is_none() && chosen_day.is_none() && time < now.time() {
        day += Duration::days(1);
    }
    let start = day.and_time(time);
    let mut end = match (end_time, lasts) {
        (Some(end), _) => day.and_time(end),
        (None, Some(time)) => start + time,
        _ => start + Duration::hours(1),
    };
    if end <= start {
        end += Duration::days(1); // it goes past midnight
    }
    Ok(NewEvent { title, start, end, all_day: false, repeat })
}

/// For the "jump to" box: "3 mar", "in 6 weeks", "next friday", "march 2027".
pub fn jump(text: &str, today: NaiveDate) -> Option<NaiveDate> {
    let lower = text.to_lowercase();
    let words: Vec<&str> = lower.split_whitespace().collect();
    if let (Some(month), Some(year)) = (words.first().and_then(|w| month_name(w)), words.get(1).and_then(|w| w.parse::<i32>().ok())) {
        if year > 1900 && words.len() == 2 {
            return NaiveDate::from_ymd_opt(year, month, 1);
        }
    }
    if words.len() == 1 {
        if let Some(month) = month_name(words[0]) {
            return coming_date(today, month, 1);
        }
        if let Some(year) = words[0].parse::<i32>().ok().filter(|y| (1900..2200).contains(y)) {
            return NaiveDate::from_ymd_opt(year, 1, 1);
        }
    }
    read_date(&words, today).map(|(date, _)| date)
}

/// What time it is somewhere else when it's this time here.
pub fn world_clock(zone_name: &str, minutes_from_now: i64) -> Option<Value> {
    let zone: Tz = zone_name.parse().ok()?;
    let here = Local::now() + Duration::minutes(minutes_from_now);
    let there = here.with_timezone(&zone);
    let city = zone_name.rsplit('/').next().unwrap_or(zone_name).replace('_', " ");
    let days = (there.date_naive() - here.date_naive()).num_days();
    Some(json!({ "zone": zone_name, "city": city, "hour": there.hour(), "minute": there.minute(), "days": days }))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn at(text: &str) -> NaiveDateTime {
        NaiveDateTime::parse_from_str(text, "%Y-%m-%d %H:%M").unwrap()
    }
    fn day(text: &str) -> NaiveDate {
        NaiveDate::parse_from_str(text, "%Y-%m-%d").unwrap()
    }
    // A Wednesday afternoon.
    fn now() -> NaiveDateTime {
        at("2026-12-30 14:00")
    }

    #[test]
    fn typed_events() {
        let check = |text: &str, title: &str, start: &str, end: &str| {
            let event = understand(text, now(), None).unwrap();
            assert_eq!((event.title.as_str(), event.start, event.end), (title, at(start), at(end)), "{text}");
        };
        check("dentist fri 3pm for 45m", "dentist", "2027-01-01 15:00", "2027-01-01 15:45");
        check("Lunch with Sam tomorrow at noon", "Lunch with Sam", "2026-12-31 12:00", "2026-12-31 13:00");
        check("call mum 9am", "call mum", "2026-12-31 09:00", "2026-12-31 10:00");
        check("standup 15:30-15:45", "standup", "2026-12-30 15:30", "2026-12-30 15:45");
        check("gym 6-7:30pm today", "gym", "2026-12-30 18:00", "2026-12-30 19:30");
        check("party sat from 10pm until 2am", "party", "2027-01-02 22:00", "2027-01-03 02:00");
        check("review in 2 weeks 10am for 1h30m", "review", "2027-01-13 10:00", "2027-01-13 11:30");
        check("Trip to May's house on 3 mar 2pm for 2 hours", "Trip to May's house", "2027-03-03 14:00", "2027-03-03 16:00");
        check("next friday film 8pm", "film", "2027-01-08 20:00", "2027-01-08 21:00");
    }

    #[test]
    fn all_day_and_repeating() {
        let event = understand("Mum's birthday 14 feb", now(), None).unwrap();
        assert!(event.all_day);
        assert_eq!(event.start.date(), day("2027-02-14"));
        let event = understand("bins every tuesday 7am", now(), None).unwrap();
        assert_eq!(event.repeat.as_deref(), Some("FREQ=WEEKLY"));
        assert_eq!(event.start, at("2027-01-05 07:00"));
        assert_eq!(event.title, "bins");
        assert!(understand("fri 3pm", now(), None).is_err());
        // The day that's selected in the calendar is used when none is typed.
        assert_eq!(understand("haircut 9am", now(), Some(day("2027-01-20"))).unwrap().start, at("2027-01-20 09:00"));
    }

    #[test]
    fn jumping() {
        let today = now().date();
        assert_eq!(jump("3 mar", today), Some(day("2027-03-03")));
        assert_eq!(jump("in 6 weeks", today), Some(day("2027-02-10")));
        assert_eq!(jump("next friday", today), Some(day("2027-01-08")));
        assert_eq!(jump("march 2028", today), Some(day("2028-03-01")));
        assert_eq!(jump("29 feb", today), Some(day("2028-02-29")));
        assert_eq!(jump("banana", today), None);
    }

    fn find(text: &str, from: &str, to: &str, zone: Tz) -> Vec<Event> {
        events_in(text, day(from), day(to), "test", Path::new("x.ics"), false, zone)
    }

    #[test]
    fn weekly_meeting_stays_at_nine_when_clocks_change() {
        // London clocks go forward on 29 March 2026.
        let text = "BEGIN:VEVENT\nUID:1\nSUMMARY:Team\nDTSTART;TZID=Europe/London:20260316T090000\nDTEND;TZID=Europe/London:20260316T100000\nRRULE:FREQ=WEEKLY\nEND:VEVENT";
        let times: Vec<_> = find(text, "2026-03-20", "2026-04-08", Tz::Europe__London).iter().map(|e| e.start).collect();
        assert_eq!(times, [at("2026-03-23 09:00"), at("2026-03-30 09:00"), at("2026-04-06 09:00")]);
        // From New York the gap changes, because the US already moved its clocks.
        let times: Vec<_> = find(text, "2026-03-20", "2026-04-01", Tz::America__New_York).iter().map(|e| e.start).collect();
        assert_eq!(times, [at("2026-03-23 05:00"), at("2026-03-30 04:00")]);
    }

    #[test]
    fn skipped_and_moved_days() {
        let text = "BEGIN:VEVENT\nUID:9\nSUMMARY:Class\nDTSTART;TZID=America/New_York:20260907T100000\nDURATION:PT1H\nRRULE:FREQ=WEEKLY;COUNT=5\nEXDATE;TZID=America/New_York:20260914T100000\nEND:VEVENT\nBEGIN:VEVENT\nUID:9\nSUMMARY:Class (moved)\nRECURRENCE-ID;TZID=America/New_York:20260921T100000\nDTSTART;TZID=America/New_York:20260922T140000\nDURATION:PT1H\nEND:VEVENT";
        let events = find(text, "2026-09-01", "2026-12-31", Tz::America__New_York);
        let mut times: Vec<_> = events.iter().map(|e| e.start).collect();
        times.sort();
        assert_eq!(times, [at("2026-09-07 10:00"), at("2026-09-22 14:00"), at("2026-09-28 10:00"), at("2026-10-05 10:00")]);
    }

    #[test]
    fn last_friday_of_the_month_and_long_events() {
        let text = "BEGIN:VEVENT\nUID:2\nSUMMARY:Payday\nDTSTART;VALUE=DATE:20260130\nRRULE:FREQ=MONTHLY;BYDAY=-1FR\nEND:VEVENT";
        let days: Vec<_> = find(text, "2026-02-01", "2026-04-30", Tz::UTC).iter().map(|e| e.start.date()).collect();
        assert_eq!(days, [day("2026-02-27"), day("2026-03-27"), day("2026-04-24")]);
        // A holiday that began last month still shows, but not the day after it ends.
        let text = "BEGIN:VEVENT\nUID:3\nSUMMARY:Holiday\nDTSTART;VALUE=DATE:20260628\nDTEND;VALUE=DATE:20260704\nEND:VEVENT";
        assert_eq!(find(text, "2026-07-01", "2026-07-31", Tz::UTC).len(), 1);
        assert_eq!(find(text, "2026-07-04", "2026-07-31", Tz::UTC).len(), 0);
    }

    #[test]
    fn alarms_and_split_lines() {
        let text = "BEGIN:VCALENDAR\r\nBEGIN:VEVENT\r\nUID:4\r\nSUMMARY:A very lo\r\n ng name\\, with a comma\r\nDTSTART:20260505T120000Z\r\nBEGIN:VALARM\r\nSUMMARY:Not this\r\nTRIGGER:-PT10M\r\nEND:VALARM\r\nEND:VEVENT\r\nEND:VCALENDAR";
        let events = find(text, "2026-05-05", "2026-05-05", Tz::Asia__Seoul);
        assert_eq!(events[0].title, "A very long name, with a comma");
        assert_eq!(events[0].start, at("2026-05-05 21:00"));
    }

    #[test]
    fn save_then_read_then_delete() {
        let folder = std::env::temp_dir().join(format!("waxwing-cal-{}", std::process::id()));
        fs::remove_dir_all(&folder).ok();
        let calendar = Calendar { folder: folder.clone(), feeds: folder.join("none") };
        let event = understand("semi; colon, test 3 mar 2pm", now(), None).unwrap();
        let file = calendar.add(&event).unwrap();
        let found = calendar.between(day("2027-03-01"), day("2027-03-31"));
        assert_eq!(found.len(), 1);
        assert_eq!(found[0].title, "semi; colon, test");
        assert_eq!(found[0].start, at("2027-03-03 14:00"));
        assert!(calendar.delete("/etc/passwd").is_err());
        calendar.delete(file.to_str().unwrap()).unwrap();
        assert!(calendar.between(day("2027-03-01"), day("2027-03-31")).is_empty());
    }
}
