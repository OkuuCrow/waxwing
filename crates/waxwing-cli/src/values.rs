//! Reading and changing settings.

use crate::talk::{ask, items, say, say_json, tell, text, Done};
use serde_json::{json, Value};

/// Turns what you typed into the right kind of value for a setting.
/// "info" is that setting's entry from data/settings.json.
pub fn parse(info: &Value, typed: &str) -> Result<Value, String> {
    let key = text(info, "key");
    let as_json: Option<Value> = serde_json::from_str(typed).ok();

    match text(info, "type") {
        "bool" => match typed.to_lowercase().as_str() {
            "true" | "on" | "yes" | "1" => Ok(json!(true)),
            "false" | "off" | "no" | "0" => Ok(json!(false)),
            _ => Err(format!("{key} is a switch. Use on or off.")),
        },
        "int" => match typed.parse::<f64>() {
            Ok(number) if number.fract() == 0.0 => Ok(json!(number as i64)),
            _ => Err(format!("{key} should be a whole number, like {}.", info["default"])),
        },
        "float" => match typed.parse::<f64>() {
            Ok(number) if number.is_finite() => Ok(json!(number)),
            _ => Err(format!("{key} should be a number, like {}.", info["default"])),
        },
        "list" => {
            if let Some(Value::Array(list)) = as_json {
                return Ok(Value::Array(list));
            }
            let words = typed.split(',').map(str::trim).filter(|word| !word.is_empty());
            Ok(json!(words.collect::<Vec<_>>()))
        }
        "table" | "tables" => as_json.ok_or(format!("{key} is too big for plain text. Write it as JSON, or use the Settings app.")),
        "color" => Ok(json!(add_hash(typed.trim_matches('"')))),
        // Text, choices and palettes. A number like 24 stays text here.
        _ => match as_json {
            Some(Value::String(inside)) => Ok(json!(inside)),
            _ => Ok(json!(typed)),
        },
    }
}

/// The terminal treats # as a comment, so c8515f works too.
pub fn add_hash(colour: &str) -> String {
    let is_hex = colour.len() == 6 && colour.chars().all(|letter| letter.is_ascii_hexdigit());
    if is_hex { format!("#{colour}") } else { colour.to_string() }
}

/// How a value looks in the terminal.
fn show(value: &Value) -> String {
    match value {
        Value::String(text) => text.clone(),
        other => other.to_string(),
    }
}

pub fn get(key: Option<&str>, as_json: bool) -> Done {
    let args = match key {
        Some(key) => json!({ "key": key }),
        None => json!({}),
    };
    let answer = ask("get", args)?;
    if as_json {
        say_json(&answer);
    } else if let (None, Some(all)) = (key, answer.as_object()) {
        for (name, value) in all {
            say(format!("{name} = {value}"));
        }
    } else {
        say(show(&answer));
    }
    Ok(())
}

pub fn set(key: &str, typed: &str) -> Done {
    let schema = ask("schema", json!({}))?;
    let info = items(&schema).iter().find(|item| item["key"] == key);
    let info = info.ok_or(format!("There's no setting called {key}. See them all with: waxwing get"))?;
    let value = parse(info, typed)?;
    tell("set", json!({ "key": key, "value": value }))?;
    say(format!("{key} is now {}.", show(&value)));
    Ok(())
}

pub fn reset(key: &str) -> Done {
    tell("reset", json!({ "key": key }))?;
    let value = ask("get", json!({ "key": key }))?;
    say(format!("{key} is back to {value}."));
    Ok(())
}

pub fn reload() -> Done {
    tell("reload", json!({}))?;
    say("Read your settings file again. No problems found.");
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    fn info(kind: &str) -> Value {
        json!({ "key": "a.b", "type": kind, "default": 34 })
    }

    fn good(kind: &str, typed: &str) -> Value {
        parse(&info(kind), typed).unwrap()
    }

    #[test]
    fn switches() {
        assert_eq!(good("bool", "on"), json!(true));
        assert_eq!(good("bool", "False"), json!(false));
        assert!(parse(&info("bool"), "maybe").is_err());
    }

    #[test]
    fn numbers() {
        assert_eq!(good("int", "40"), json!(40));
        assert_eq!(good("int", "-3"), json!(-3));
        assert!(parse(&info("int"), "40.5").is_err());
        assert!(parse(&info("int"), "tall").unwrap_err().contains("like 34"));
        assert_eq!(good("float", "0.5"), json!(0.5));
        assert!(parse(&info("float"), "NaN").is_err());
    }

    #[test]
    fn lists_work_both_ways() {
        assert_eq!(good("list", "cpu,ram"), json!(["cpu", "ram"]));
        assert_eq!(good("list", "cpu, ram ,"), json!(["cpu", "ram"]));
        assert_eq!(good("list", r#"["a,b"]"#), json!(["a,b"]));
        assert_eq!(good("list", ""), json!([]));
    }

    #[test]
    fn text_stays_text() {
        assert_eq!(good("choice", "24"), json!("24"));
        assert_eq!(good("text", "true"), json!("true"));
        assert_eq!(good("text", "\"HH:mm\""), json!("HH:mm"));
        assert_eq!(good("text", ""), json!(""));
        assert_eq!(good("color", "c8515f"), json!("#c8515f"));
        assert_eq!(good("color", "#c8515f"), json!("#c8515f"));
    }

    #[test]
    fn tables_need_json() {
        assert_eq!(good("tables", r#"[{"on":"lock"}]"#), json!([{ "on": "lock" }]));
        assert!(parse(&info("table"), "hello").is_err());
    }

    #[test]
    fn every_real_default_can_be_typed() {
        let schema: Vec<Value> = serde_json::from_str(include_str!("../../../data/settings.json")).unwrap();
        for item in &schema {
            let typed = show(&item["default"]);
            assert_eq!(parse(item, &typed).as_ref(), Ok(&item["default"]), "{}", item["key"]);
        }
    }
}
