//! Talking to waxwingd, and printing things.

use serde_json::{json, Map, Value};
use std::fmt::Display;
use std::io::{BufRead, BufReader, IsTerminal, Write};
use std::os::unix::net::UnixStream;
use std::time::Duration;

/// Every command either works or says what went wrong.
pub type Done = Result<(), String>;

/// Asks waxwingd one thing and waits for the answer.
pub fn ask(cmd: &str, args: Value) -> Result<Value, String> {
    waxwing_proto::ask(cmd, args).map_err(|problem| {
        // This is what Linux says when we waited 30 seconds for nothing.
        if problem.contains("os error 11") {
            "Waxwing took too long to answer. Try again, or run: waxwing restart".to_string()
        } else {
            problem
        }
    })
}

/// For commands where the answer doesn't matter, only that it worked.
pub fn tell(cmd: &str, args: Value) -> Done {
    ask(cmd, args).map(|_| ())
}

/// Asks the bar and panels to do something.
pub fn tell_shell(action: &str, args: &[&str]) -> Done {
    tell("shell", json!({ "action": action, "args": args }))
}

pub fn daemon_is_running() -> bool {
    UnixStream::connect(waxwing_proto::socket_path()).is_ok()
}

/// Opens a connection that hears about every change.
pub fn listen() -> Result<BufReader<UnixStream>, String> {
    let not_running = |_| "Waxwing isn't running. Start it with: waxwing start".to_string();
    let mut stream = UnixStream::connect(waxwing_proto::socket_path()).map_err(not_running)?;
    stream.set_read_timeout(Some(Duration::from_secs(5))).ok();
    writeln!(stream, "{}", json!({ "id": 1, "cmd": "listen" })).map_err(|e| e.to_string())?;
    Ok(BufReader::new(stream))
}

/// Everything waxwingd knows right now, like "wallpaper" and "clipboard".
pub fn topics() -> Result<Map<String, Value>, String> {
    let mut found = Map::new();
    for line in listen()?.lines() {
        let line = line.map_err(|_| "Waxwing took too long to answer. Try: waxwing restart".to_string())?;
        let message: Value = serde_json::from_str(&line).map_err(|e| e.to_string())?;
        if message["event"] == "ready" {
            return Ok(found);
        }
        if let Some(name) = message["topic"].as_str() {
            found.insert(name.to_string(), message["data"].clone());
        }
    }
    Err("Waxwing closed the connection before answering.".to_string())
}

pub fn topic(name: &str) -> Result<Value, String> {
    Ok(topics()?.remove(name).unwrap_or(Value::Null))
}

/// Prints one line. println! would crash if you pipe into "head", this doesn't.
pub fn say(text: impl Display) {
    writeln!(std::io::stdout(), "{text}").ok();
}

pub fn say_json(value: &Value) {
    say(serde_json::to_string_pretty(value).unwrap_or_default());
}

/// Text from a JSON value, or nothing if it isn't text.
pub fn text<'a>(value: &'a Value, name: &str) -> &'a str {
    value[name].as_str().unwrap_or("")
}

/// The list inside a JSON value, or an empty one.
pub fn items(value: &Value) -> &[Value] {
    value.as_array().map(|list| list.as_slice()).unwrap_or(&[])
}

/// True when a person is looking, false when it goes to a file or a pipe.
pub fn on_a_screen() -> bool {
    std::io::stdout().is_terminal()
}
