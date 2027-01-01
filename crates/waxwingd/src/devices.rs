//! Your phone through KDE Connect, and how far the laptop battery charges.
//! Both already have a service that does the hard part, so we only ask it.

use crate::util;
use serde_json::{json, Value};
use zbus::blocking::{Connection, Proxy};
use zbus::zvariant::OwnedObjectPath;

// -------------------------------------------------------------------- the phone

const PHONES: &str = "org.kde.kdeconnect";
const PHONE_PATH: &str = "/modules/kdeconnect";

fn phone_part<'a>(bus: &Connection, id: &str, part: &str) -> Result<Proxy<'a>, String> {
    // The id ends up in a path, so don't let anything strange through.
    if id.is_empty() || !id.chars().all(|c| c.is_ascii_alphanumeric() || c == '_') {
        return Err("That isn't a phone I know.".into());
    }
    let (path, interface) = if part.is_empty() {
        (format!("{PHONE_PATH}/devices/{id}"), "org.kde.kdeconnect.device".to_string())
    } else {
        (format!("{PHONE_PATH}/devices/{id}/{part}"), format!("org.kde.kdeconnect.device.{part}"))
    };
    Proxy::new_owned(bus.clone(), PHONES, path, interface).map_err(|e| e.to_string())
}

/// Every phone that's connected right now: [{id, name, battery, charging}].
pub fn phones() -> Result<Value, String> {
    if !util::has_program("kdeconnect-cli") {
        return Err("Install KDE Connect to use your phone from here.".into());
    }
    let bus = Connection::session().map_err(|e| e.to_string())?;
    let service = Proxy::new(&bus, PHONES, PHONE_PATH, "org.kde.kdeconnect.daemon").map_err(|e| e.to_string())?;
    let ids: Vec<String> = service.call("devices", &(true, true)).map_err(|_| "KDE Connect isn't running.")?;
    let mut found = Vec::new();
    for id in ids {
        let name: String = phone_part(&bus, &id, "")?.get_property("name").unwrap_or_else(|_| "Phone".into());
        let battery = phone_part(&bus, &id, "battery")?;
        let charge: Option<i32> = battery.get_property("charge").ok().filter(|charge| *charge >= 0);
        let charging: bool = battery.get_property("isCharging").unwrap_or(false);
        found.push(json!({ "id": id, "name": name, "battery": charge, "charging": charging }));
    }
    Ok(json!(found))
}

/// Does one thing with a phone: ring, clipboard or send (a file).
pub fn phone_do(id: &str, what: &str, file: &str) -> Result<(), String> {
    let bus = Connection::session().map_err(|e| e.to_string())?;
    let answer = match what {
        "ring" => phone_part(&bus, id, "findmyphone")?.call_method("ring", &()),
        "clipboard" => phone_part(&bus, id, "clipboard")?.call_method("sendClipboard", &()),
        "send" => {
            let path = util::expand(file);
            if !path.is_file() {
                return Err(format!("There's no file at {}.", path.display()));
            }
            phone_part(&bus, id, "share")?.call_method("shareUrl", &(format!("file://{}", path.display()),))
        }
        _ => return Err("A phone can ring, clipboard or send.".into()),
    };
    answer.map(|_| ()).map_err(|_| "The phone didn't answer. Is it still connected?".into())
}

// ------------------------------------------------------------------ the battery

/// Finds the laptop battery, if it can stop charging early.
fn battery(bus: &Connection) -> Option<Proxy<'static>> {
    let service = "org.freedesktop.UPower";
    let power = Proxy::new(bus, service, "/org/freedesktop/UPower", service).ok()?;
    let devices: Vec<OwnedObjectPath> = power.call("EnumerateDevices", &()).ok()?;
    devices.into_iter().find_map(|path| {
        let device = Proxy::new_owned(bus.clone(), service, path, "org.freedesktop.UPower.Device").ok()?;
        device.get_property::<bool>("ChargeThresholdSupported").unwrap_or(false).then_some(device)
    })
}

/// true or false, or null when this computer can't do it.
pub fn charge_limit() -> Value {
    let Ok(bus) = Connection::system() else { return Value::Null };
    battery(&bus).and_then(|device| device.get_property::<bool>("ChargeThresholdEnabled").ok()).map(Value::Bool).unwrap_or(Value::Null)
}

/// Stopping at about 80% makes a battery last more years.
pub fn set_charge_limit(on: bool) -> Result<(), String> {
    let bus = Connection::system().map_err(|e| e.to_string())?;
    let device = battery(&bus).ok_or("This battery can't stop charging early.")?;
    device.call_method("EnableChargeThreshold", &(on,)).map(|_| ()).map_err(|_| "The system didn't allow that.".into())
}
