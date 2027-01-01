//! Sharing Wi-Fi: a QR code for a network you know, and a hotspot.
//! NetworkManager's own tool does the work.

use crate::app::App;
use crate::util;
use serde_json::{json, Value};

/// Phones understand this text in a QR code.
fn wifi_text(name: &str, password: &str) -> String {
    let safe = |text: &str| text.chars().flat_map(|c| if "\\;,:\"".contains(c) { vec!['\\', c] } else { vec![c] }).collect::<String>();
    if password.is_empty() {
        format!("WIFI:T:nopass;S:{};;", safe(name))
    } else {
        format!("WIFI:T:WPA;S:{};P:{};;", safe(name), safe(password))
    }
}

/// Makes a QR code as rows of 0 and 1.
pub fn code(text: &str) -> Result<Value, String> {
    let code = qrcode::QrCode::new(text.as_bytes()).map_err(|_| "That's too long for a QR code.")?;
    let width = code.width();
    let dots = code.to_colors();
    let rows: Vec<String> = dots.chunks(width).map(|row| row.iter().map(|dot| if *dot == qrcode::Color::Dark { '1' } else { '0' }).collect()).collect();
    Ok(json!(rows))
}

/// The QR code for a network that's saved on this computer.
pub fn share_wifi(name: &str) -> Result<Value, String> {
    let list = util::output_of("nmcli", &["-t", "-f", "UUID,TYPE", "connection", "show"]).ok_or("Sharing Wi-Fi needs NetworkManager.")?;
    for line in list.lines() {
        let Some((uuid, kind)) = line.split_once(':') else { continue };
        if !kind.contains("wireless") {
            continue;
        }
        let read = |field: &str| util::output_of("nmcli", &["-s", "-g", field, "connection", "show", uuid]).map(|text| text.trim_end_matches('\n').to_string()).unwrap_or_default();
        // -g puts a \ before every colon.
        if read("802-11-wireless.ssid").replace("\\:", ":") != name {
            continue;
        }
        let kind = read("802-11-wireless-security.key-mgmt");
        let password = read("802-11-wireless-security.psk").replace("\\:", ":").replace("\\\\", "\\");
        if !kind.is_empty() && password.is_empty() {
            return Err("This network doesn't use a normal password, so it can't be shared like this.".into());
        }
        return code(&wifi_text(name, &password));
    }
    Err(format!("{name} isn't saved on this computer."))
}

/// A password that's easy to type: no letters that look the same.
fn new_password() -> String {
    use std::io::Read;
    let letters = b"abcdefghijkmnpqrstuvwxyz23456789";
    let mut random = [0u8; 12];
    if let Ok(mut file) = std::fs::File::open("/dev/urandom") {
        file.read_exact(&mut random).ok();
    }
    random.iter().map(|byte| letters[*byte as usize % letters.len()] as char).collect()
}

pub fn start_hotspot(app: &App) -> Result<Value, String> {
    let computer = util::read_trim(std::path::Path::new("/etc/hostname")).filter(|name| !name.is_empty()).unwrap_or("waxwing".into());
    let password = new_password();
    let output = std::process::Command::new("nmcli")
        .args(["device", "wifi", "hotspot", "con-name", "Waxwing hotspot", "ssid", &computer, "password", &password])
        .output()
        .map_err(|_| "A hotspot needs NetworkManager.")?;
    if !output.status.success() {
        let problem = String::from_utf8_lossy(&output.stderr);
        return Err(format!("Couldn't start the hotspot: {}", problem.trim().trim_start_matches("Error: ")));
    }
    let hotspot = json!({ "name": computer, "password": password, "code": code(&wifi_text(&computer, &password))? });
    app.hub.publish("hotspot", hotspot.clone());
    Ok(hotspot)
}

pub fn stop_hotspot(app: &App) -> Result<(), String> {
    // Forget it completely, because the next one gets a new password.
    util::output_of("nmcli", &["connection", "delete", "Waxwing hotspot"]);
    app.hub.publish("hotspot", Value::Null);
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn wifi_codes() {
        assert_eq!(wifi_text("Bird;house", "a:b\\c"), "WIFI:T:WPA;S:Bird\\;house;P:a\\:b\\\\c;;");
        assert_eq!(wifi_text("Cafe", ""), "WIFI:T:nopass;S:Cafe;;");
        let rows = code("hello").unwrap();
        let rows = rows.as_array().unwrap();
        // The smallest code is 21 dots wide, and starts with its corner square.
        assert_eq!(rows.len(), 21);
        assert!(rows[0].as_str().unwrap().starts_with("1111111"));
    }

    #[test]
    fn passwords_are_long_and_different() {
        let (a, b) = (new_password(), new_password());
        assert!(a.len() == 12 && a != b);
    }
}
