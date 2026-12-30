//! Calendar and timers.

use crate::talk::{ask, items, say, say_json, tell, text, Done};
use chrono::{Days, Local, NaiveDate, NaiveDateTime};
use serde_json::{json, Value};

fn day_of(event: &Value) -> Option<NaiveDate> {
    // Dates look like 2026-12-30T14:00, or just 2026-12-30.
    NaiveDate::parse_from_str(text(event, "start").get(..10)?, "%Y-%m-%d").ok()
}

fn time_of(event: &Value, name: &str) -> String {
    let time = NaiveDateTime::parse_from_str(text(event, name), "%Y-%m-%dT%H:%M");
    time.map(|time| time.format("%H:%M").to_string()).unwrap_or_default()
}

/// Like "14:00 to 15:00  Dentist (High Street)".
fn describe(event: &Value) -> String {
    let when = if event["all_day"] == true {
        "all day".to_string()
    } else {
        format!("{} to {}", time_of(event, "start"), time_of(event, "end"))
    };
    let place = match text(event, "place") {
        "" => String::new(),
        place => format!(" ({place})"),
    };
    format!("{when:<14}  {}{place}", text(event, "title"))
}

pub fn list(days: u64, as_json: bool) -> Done {
    let today = Local::now().date_naive();
    let last = today.checked_add_days(Days::new(days.max(1) - 1)).ok_or("That's too many days.")?;
    let events = ask("calendar.events", json!({ "from": today.to_string(), "to": last.to_string() }))?;
    if as_json {
        say_json(&events);
        return Ok(());
    }
    if items(&events).is_empty() {
        say(format!("Nothing until {}.", last.format("%a %-d %b")));
    }
    let mut shown = None;
    for event in items(&events) {
        let day = day_of(event);
        if day != shown {
            say(day.map(|day| day.format("%a %-d %b").to_string()).unwrap_or_default());
            shown = day;
        }
        say(format!("  {}", describe(event)));
    }
    Ok(())
}

pub fn add(words: &[String], as_json: bool) -> Done {
    let event = ask("calendar.add", json!({ "text": words.join(" ") }))?;
    if as_json {
        say_json(&event);
        return Ok(());
    }
    let day = day_of(&event).map(|day| day.format("%a %-d %b %Y").to_string()).unwrap_or_default();
    say(format!("Added on {day}: {}", describe(&event)));
    Ok(())
}

pub fn jump(words: &[String], as_json: bool) -> Done {
    let typed = words.join(" ");
    let answer = ask("calendar.jump", json!({ "text": typed }))?;
    if as_json {
        say_json(&answer);
        return Ok(());
    }
    let day = answer.as_str().ok_or(format!("I don't know which day \"{typed}\" is. Try something like \"next friday\" or \"3 march\"."))?;
    let nice = NaiveDate::parse_from_str(day, "%Y-%m-%d").map(|day| day.format("  (%A %-d %B %Y)").to_string()).unwrap_or_default();
    say(format!("{day}{nice}"));
    Ok(())
}

/// Minutes can be a half, like 1.5.
fn to_seconds(minutes: f64) -> Result<u64, String> {
    let seconds = (minutes * 60.0).round();
    if (1.0..=864000.0).contains(&seconds) {
        Ok(seconds as u64)
    } else {
        Err("A timer needs a number of minutes, like: waxwing timer 10 tea".to_string())
    }
}

pub fn timer(minutes: f64, label: &[String]) -> Done {
    let seconds = to_seconds(minutes)?;
    tell("timer.start", json!({ "kind": "timer", "seconds": seconds, "label": label.join(" ") }))?;
    say(format!("Timer set for {minutes} min. Stop it with: waxwing timer-stop"));
    Ok(())
}

pub fn focus() -> Done {
    let minutes = ask("get", json!({ "key": "calendar.focus_minutes" }))?.as_f64().unwrap_or(25.0);
    tell("timer.start", json!({ "kind": "focus", "seconds": to_seconds(minutes)?, "label": "" }))?;
    say(format!("Focus time, {minutes} min. Stop it with: waxwing timer-stop"));
    Ok(())
}

pub fn stop_timer() -> Done {
    tell("timer.stop", json!({}))?;
    say("Timer stopped.");
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn events_read_well() {
        let event = json!({ "title": "Dentist", "place": "High Street", "start": "2026-12-30T14:00", "end": "2026-12-30T15:00", "all_day": false });
        assert_eq!(describe(&event), "14:00 to 15:00  Dentist (High Street)");
        assert_eq!(day_of(&event), NaiveDate::from_ymd_opt(2026, 12, 30));
        let day = json!({ "title": "Holiday", "start": "2026-12-31", "all_day": true });
        assert_eq!(describe(&day), "all day         Holiday");
        assert_eq!(day_of(&json!({})), None);
    }

    #[test]
    fn timer_lengths() {
        assert_eq!(to_seconds(1.5), Ok(90));
        assert!(to_seconds(0.0).is_err());
        assert!(to_seconds(-5.0).is_err());
        assert!(to_seconds(f64::NAN).is_err());
    }
}
