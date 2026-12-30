//! Makes sure the screen is locked before the computer sleeps.
//!
//! logind lets us ask for a short delay. We lock the screen, wait until it's
//! really covered, and only then let the computer sleep. The other things we
//! ask the system bus for are here too.

use crate::app::App;
use crate::util;
use std::sync::Arc;
use std::time::Duration;
use zbus::blocking::{Connection, Proxy};
use zbus::zvariant::{OwnedFd, OwnedObjectPath};

const PLACE: &str = "org.freedesktop.login1";
const MANAGER: &str = "org.freedesktop.login1.Manager";

fn ask_for_delay(manager: &Proxy) -> Option<OwnedFd> {
    let result: zbus::Result<OwnedFd> = manager.call("Inhibit", &("sleep", "Waxwing", "Locking the screen first", "delay"));
    match result {
        Ok(delay) => Some(delay),
        Err(error) => {
            util::log(&format!("Couldn't ask for time to lock before sleep: {error}"));
            None
        }
    }
}

pub fn watch(app: Arc<App>) {
    let Ok(bus) = Connection::system() else {
        util::log("No system bus, so locking before sleep is off.");
        return;
    };
    app.hub.publish("power_profiles", has_power_profiles(&bus).into());
    watch_lock_requests(&bus, app.clone());

    let Ok(manager) = Proxy::new(&bus, PLACE, "/org/freedesktop/login1", MANAGER) else { return };
    let mut delay = ask_for_delay(&manager);
    let Ok(signals) = manager.receive_signal("PrepareForSleep") else { return };
    for signal in signals {
        let going_to_sleep: bool = signal.body().deserialize().unwrap_or(false);
        if going_to_sleep {
            if app.settings.lock().unwrap().flag("lock.before_sleep") {
                app.lock_screen();
                // logind waits 5 seconds at most, so don't take longer than that.
                app.wait_until_locked(Duration::from_secs(4));
            }
            // Letting go of this tells logind it can sleep now.
            drop(delay.take());
        } else {
            delay = ask_for_delay(&manager);
            app.hub.event("woke", serde_json::Value::Null);
        }
    }
}

/// Is there a service that can switch between saving power and going fast?
fn has_power_profiles(bus: &Connection) -> bool {
    let Ok(list) = Proxy::new(bus, "org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus") else { return false };
    // It may be running already, or start by itself when somebody asks for it.
    ["ListNames", "ListActivatableNames"].iter().any(|which| {
        let names: Vec<String> = list.call(*which, &()).unwrap_or_default();
        names.iter().any(|name| name == "org.freedesktop.UPower.PowerProfiles")
    })
}

/// "loginctl lock-session" should work too.
fn watch_lock_requests(bus: &Connection, app: Arc<App>) {
    let bus = bus.clone();
    std::thread::spawn(move || {
        let Ok(manager) = Proxy::new(&bus, PLACE, "/org/freedesktop/login1", MANAGER) else { return };
        let session: zbus::Result<OwnedObjectPath> = manager.call("GetSession", &("auto",));
        let Ok(session) = session else { return };
        let Ok(session) = Proxy::new(&bus, PLACE, session, "org.freedesktop.login1.Session") else { return };
        let Ok(signals) = session.receive_signal("Lock") else { return };
        for _ in signals {
            app.lock_screen();
        }
    });
}
