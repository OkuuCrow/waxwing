//! The weather forecast. It's off until you turn it on and choose a place.
//! The data is from open-meteo.com. It's free and needs no account.

use crate::app::App;
use crate::util;
use serde_json::{json, Value};
use std::process::Command;

/// Tests can point these at a pretend server.
fn server(name: &str) -> String {
    std::env::var("WAXWING_TEST_WEATHER").unwrap_or(format!("https://{name}.open-meteo.com"))
}

fn download(address: &str) -> Result<Value, String> {
    let output = Command::new("curl")
        .args(["-fsS", "--max-time", "20", "--max-filesize", "2000000", "--proto", "=http,https", "--", address])
        .output()
        .map_err(|_| "The forecast needs curl. Install it and try again.")?;
    if !output.status.success() {
        return Err("Couldn't reach open-meteo.com. Are you online?".into());
    }
    serde_json::from_slice(&output.stdout).map_err(|_| "open-meteo.com sent something I can't read.".into())
}

/// Finds places by name: [{name, detail, latitude, longitude}].
pub fn find(name: &str) -> Result<Value, String> {
    let name = name.trim();
    if name.len() < 2 {
        return Ok(json!([]));
    }
    // Everything except letters and numbers gets written as %20 and so on.
    let safe: String = name.bytes().map(|b| if b.is_ascii_alphanumeric() { (b as char).to_string() } else { format!("%{b:02X}") }).collect();
    let answer = download(&format!("{}/v1/search?name={safe}&count=6&format=json", server("geocoding-api")))?;
    let places = answer["results"].as_array().cloned().unwrap_or_default();
    let places: Vec<Value> = places
        .iter()
        .map(|place| {
            let parts: Vec<&str> = [&place["admin1"], &place["country"]].iter().filter_map(|part| part.as_str()).filter(|part| !part.is_empty()).collect();
            json!({ "name": place["name"], "detail": parts.join(", "), "latitude": round(&place["latitude"]), "longitude": round(&place["longitude"]) })
        })
        .collect();
    Ok(Value::Array(places))
}

/// Two decimals is about a kilometre. The forecast doesn't need more.
fn round(number: &Value) -> f64 {
    (number.as_f64().unwrap_or(0.0) * 100.0).round() / 100.0
}

/// Gets a new forecast and sends it to the shell. If that fails, the old
/// one stays, with a note about it.
pub fn refresh(app: &App) {
    let (on, place, latitude, longitude, warn) = {
        let settings = app.settings.lock().unwrap();
        (settings.flag("weather.on"), settings.text("weather.place"), settings.number("weather.latitude"), settings.number("weather.longitude"), settings.flag("weather.rain"))
    };
    if !on || place.is_empty() {
        app.hub.publish("weather", Value::Null);
        return;
    }
    let address = format!(
        "{}/v1/forecast?latitude={latitude:.2}&longitude={longitude:.2}\
         &current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,wind_speed_10m,is_day\
         &hourly=temperature_2m,weather_code,precipitation_probability,is_day\
         &daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,sunrise,sunset\
         &timezone=auto&forecast_days=7&forecast_hours=25",
        server("api")
    );
    let old = app.hub.get("weather");
    match download(&address).and_then(|answer| tidy(&answer)) {
        Ok(mut new) => {
            new["place"] = json!(place);
            new["checked"] = json!(util::now());
            if warn {
                if let Some(coming) = wet_soon(&new, &old) {
                    app.hub.event("rain", coming);
                }
            }
            app.hub.publish("weather", new);
        }
        Err(problem) => {
            let mut kept = if old["place"] == place.as_str() { old } else { json!({ "place": place }) };
            kept["problem"] = json!(problem);
            app.hub.publish("weather", kept);
        }
    }
}

/// The answer has one list for each thing. We want one item for each hour.
fn tidy(answer: &Value) -> Result<Value, String> {
    let now = &answer["current"];
    if !now["temperature_2m"].is_number() {
        return Err("open-meteo.com sent something I can't read.".into());
    }
    let rows = |group: &Value, names: &[(&str, &str)]| -> Vec<Value> {
        let count = group["time"].as_array().map(|list| list.len()).unwrap_or(0);
        (0..count)
            .map(|i| {
                let mut row = json!({ "time": group["time"][i] });
                for (ours, theirs) in names {
                    row[*ours] = group[*theirs][i].clone();
                }
                row
            })
            .collect()
    };
    Ok(json!({
        "now": { "temperature": now["temperature_2m"], "feels": now["apparent_temperature"], "humidity": now["relative_humidity_2m"], "code": now["weather_code"], "wind": now["wind_speed_10m"], "day": now["is_day"] != 0 },
        "hours": rows(&answer["hourly"], &[("temperature", "temperature_2m"), ("code", "weather_code"), ("chance", "precipitation_probability"), ("day", "is_day")]),
        "days": rows(&answer["daily"], &[("code", "weather_code"), ("high", "temperature_2m_max"), ("low", "temperature_2m_min"), ("chance", "precipitation_probability_max"), ("sunrise", "sunrise"), ("sunset", "sunset")]),
    }))
}

/// Drizzle, rain, snow, showers and thunder. Fog and clouds are lower.
fn is_wet(code: &Value) -> bool {
    code.as_u64().is_some_and(|code| code >= 51)
}
fn is_snow(code: &Value) -> bool {
    code.as_u64().is_some_and(|code| (71..=77).contains(&code) || code == 85 || code == 86)
}

/// It's dry now, and it won't be in the next hour. Only says it once.
fn wet_soon(new: &Value, old: &Value) -> Option<Value> {
    // The first hour in the list is the one we're in now.
    let coming = |forecast: &Value| !is_wet(&forecast["now"]["code"]) && is_wet(&forecast["hours"][1]["code"]) && forecast["hours"][1]["chance"].as_f64().unwrap_or(0.0) >= 50.0;
    if coming(new) && !coming(old) {
        return Some(json!({ "snow": is_snow(&new["hours"][1]["code"]), "chance": new["hours"][1]["chance"] }));
    }
    None
}

#[cfg(test)]
mod tests {
    use super::*;

    fn answer(now: u64, next: u64, chance: u64) -> Value {
        json!({
            "current": { "temperature_2m": 3.4, "apparent_temperature": 0.1, "relative_humidity_2m": 81, "weather_code": now, "wind_speed_10m": 12.0, "is_day": 1 },
            "hourly": { "time": ["2026-12-31T13:00", "2026-12-31T14:00"], "temperature_2m": [3.4, 3.0], "weather_code": [now, next], "precipitation_probability": [0, chance], "is_day": [1, 1] },
            "daily": { "time": ["2026-12-31"], "weather_code": [next], "temperature_2m_max": [4.0], "temperature_2m_min": [-1.0], "precipitation_probability_max": [chance], "sunrise": ["2026-12-31T07:20"], "sunset": ["2026-12-31T16:38"] },
        })
    }

    #[test]
    fn turns_lists_into_rows() {
        let tidied = tidy(&answer(3, 71, 80)).unwrap();
        assert_eq!(tidied["hours"][1]["code"], 71);
        assert_eq!(tidied["days"][0]["low"], -1.0);
        assert_eq!(tidied["now"]["day"], true);
        assert!(tidy(&json!({ "error": true })).is_err());
    }

    #[test]
    fn warns_once() {
        let dry = tidy(&answer(3, 2, 0)).unwrap();
        let snow = tidy(&answer(3, 71, 80)).unwrap();
        assert_eq!(wet_soon(&snow, &dry).unwrap()["snow"], true);
        assert!(wet_soon(&snow, &snow).is_none());
        assert!(wet_soon(&dry, &Value::Null).is_none());
        // Already raining, so there's nothing to warn about.
        assert!(wet_soon(&tidy(&answer(61, 61, 90)).unwrap(), &dry).is_none());
    }
}
