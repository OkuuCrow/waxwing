//! USB sticks, memory cards and other drives you can take out.
//! udisks does the real work, so this never needs to be root.

use crate::app::App;
use crate::util;
use serde_json::{json, Value};
use std::io::BufRead;
use std::process::{Command, Stdio};
use std::sync::Arc;

/// Finds the parts of drives you can take out, in what lsblk says.
fn find(answer: &Value) -> Vec<Value> {
    let mut found = Vec::new();
    for drive in answer["blockdevices"].as_array().cloned().unwrap_or_default() {
        let removable = drive["rm"] == true || drive["hotplug"] == true;
        let kind = drive["type"].as_str().unwrap_or("");
        if !removable || !["disk", "rom"].contains(&kind) {
            continue;
        }
        // A drive without partitions can hold files itself.
        let parts = drive["children"].as_array().cloned().unwrap_or_else(|| vec![drive.clone()]);
        for part in parts {
            if part["fstype"].is_null() {
                continue;
            }
            let model = drive["model"].as_str().unwrap_or("").trim().to_string();
            let name = part["label"].as_str().map(String::from).filter(|label| !label.is_empty());
            found.push(json!({
                "device": part["path"],
                "drive": drive["path"],
                "name": name.unwrap_or(if model.is_empty() { "Drive".into() } else { model }),
                "size": part["size"],
                "mount": part["mountpoint"],
                "locked": part["fstype"] == "crypto_LUKS",
            }));
        }
    }
    found
}

pub fn refresh(app: &App) {
    let text = util::output_of("lsblk", &["-J", "-b", "-o", "PATH,TYPE,RM,HOTPLUG,FSTYPE,LABEL,SIZE,MOUNTPOINT,MODEL"]).unwrap_or_default();
    let answer: Value = serde_json::from_str(&text).unwrap_or_default();
    let new = json!(find(&answer));
    if new != app.hub.get("drives") {
        app.hub.publish("drives", new);
    }
}

/// Waits for drives to come and go. udevadm sleeps until something happens.
pub fn watch(app: Arc<App>) {
    refresh(&app);
    let child = Command::new("udevadm").args(["monitor", "--udev", "--subsystem-match=block"]).stdin(Stdio::null()).stdout(Stdio::piped()).stderr(Stdio::null()).spawn();
    let Ok(mut child) = child else { return };
    let Some(output) = child.stdout.take() else { return };
    app.keep_until_stop(child);
    for line in std::io::BufReader::new(output).lines() {
        if line.is_ok_and(|line| line.contains("(block)")) {
            // One stick gives a few of these at once. Let it settle.
            std::thread::sleep(std::time::Duration::from_millis(400));
            refresh(&app);
        }
    }
}

fn udisks(args: &[&str]) -> Result<String, String> {
    let output = Command::new("udisksctl").args(args).stdin(Stdio::null()).output().map_err(|_| "Drives need udisks2. Install it and try again.")?;
    if output.status.success() {
        return Ok(String::from_utf8_lossy(&output.stdout).to_string());
    }
    let problem = String::from_utf8_lossy(&output.stderr).to_string();
    if problem.contains("busy") {
        return Err("Something is still using that drive. Close its files and try again.".into());
    }
    Err(problem.rsplit(": ").next().unwrap_or("That didn't work.").trim().to_string())
}

/// Only our own list counts, so nobody can eject the system disk with this.
fn known(app: &App, device: &str) -> Result<Value, String> {
    app.hub.get("drives").as_array().and_then(|list| list.iter().find(|d| d["device"] == device).cloned()).ok_or("That drive isn't there any more.".into())
}

pub fn open(app: &App, device: &str) -> Result<Value, String> {
    let drive = known(app, device)?;
    if drive["locked"] == true {
        return Err("That drive has a password. Open it in your file manager.".into());
    }
    if drive["mount"].is_null() {
        udisks(&["mount", "-b", device, "--no-user-interaction"])?;
        refresh(app);
    }
    let mount = known(app, device)?["mount"].clone();
    util::start("xdg-open", &[mount.as_str().unwrap_or("/")]);
    Ok(mount)
}

pub fn eject(app: &App, device: &str) -> Result<(), String> {
    let drive = known(app, device)?;
    let whole = drive["drive"].as_str().unwrap_or(device).to_string();
    // Everything on the same stick has to be closed first.
    for part in app.hub.get("drives").as_array().cloned().unwrap_or_default() {
        if part["drive"] == drive["drive"] && !part["mount"].is_null() {
            udisks(&["unmount", "-b", part["device"].as_str().unwrap_or(""), "--no-user-interaction"])?;
        }
    }
    // Card readers can't power off, and that's fine. It's safe by now.
    udisks(&["power-off", "-b", &whole, "--no-user-interaction"]).ok();
    refresh(app);
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn only_drives_you_can_take_out() {
        let answer = json!({ "blockdevices": [
            { "path": "/dev/nvme0n1", "type": "disk", "rm": false, "hotplug": false, "children": [{ "path": "/dev/nvme0n1p1", "fstype": "ext4", "mountpoint": "/" }] },
            { "path": "/dev/sda", "type": "disk", "rm": true, "hotplug": true, "model": "Cruzer ", "children": [
                { "path": "/dev/sda1", "fstype": "vfat", "label": "PHOTOS", "size": 16, "mountpoint": null },
                { "path": "/dev/sda2", "fstype": "ext4", "label": null, "size": 16, "mountpoint": "/run/media/me/x" },
                { "path": "/dev/sda3", "fstype": null } ] },
            { "path": "/dev/sdb", "type": "disk", "rm": true, "hotplug": true, "fstype": "exfat", "label": "CARD", "model": null },
        ]});
        let names: Vec<String> = find(&answer).iter().map(|d| d["name"].as_str().unwrap().to_string()).collect();
        assert_eq!(names, ["PHOTOS", "Cruzer", "CARD"]);
        assert!(find(&Value::Null).is_empty());
    }
}
