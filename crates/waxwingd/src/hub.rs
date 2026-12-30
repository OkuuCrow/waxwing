//! Keeps the newest version of every "topic" and sends changes to whoever is
//! connected. A topic is just a name with some JSON, like "palette".

use serde_json::{json, Value};
use std::collections::BTreeMap;
use std::sync::mpsc::Sender;
use std::sync::Mutex;

#[derive(Default)]
pub struct Hub {
    topics: Mutex<BTreeMap<String, Value>>,
    listeners: Mutex<Vec<(u64, Sender<String>)>>,
    next_id: Mutex<u64>,
}

impl Hub {
    /// Saves a topic and tells everyone, but only if it really changed.
    pub fn publish(&self, topic: &str, data: Value) {
        {
            let mut topics = self.topics.lock().unwrap();
            if topics.get(topic) == Some(&data) {
                return;
            }
            topics.insert(topic.to_string(), data.clone());
        }
        self.send(json!({ "topic": topic, "data": data }));
    }

    /// Tells everyone something once, without saving it.
    pub fn event(&self, name: &str, data: Value) {
        self.send(json!({ "event": name, "data": data }));
    }

    pub fn get(&self, topic: &str) -> Value {
        self.topics.lock().unwrap().get(topic).cloned().unwrap_or(Value::Null)
    }

    fn send(&self, message: Value) {
        let line = message.to_string();
        // Sending fails when a program has gone away, so forget those.
        self.listeners.lock().unwrap().retain(|(_, sender)| sender.send(line.clone()).is_ok());
    }

    /// Adds a listener and gives it everything we know so far.
    pub fn listen(&self, sender: Sender<String>) -> u64 {
        for (topic, data) in self.topics.lock().unwrap().iter() {
            sender.send(json!({ "topic": topic, "data": data }).to_string()).ok();
        }
        sender.send(json!({ "event": "ready", "data": null }).to_string()).ok();
        let mut next = self.next_id.lock().unwrap();
        *next += 1;
        self.listeners.lock().unwrap().push((*next, sender));
        *next
    }

    pub fn forget(&self, id: u64) {
        self.listeners.lock().unwrap().retain(|(other, _)| *other != id);
    }

    pub fn listener_count(&self) -> usize {
        self.listeners.lock().unwrap().len()
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::sync::mpsc::channel;

    #[test]
    fn new_listeners_get_old_news_and_repeats_are_skipped() {
        let hub = Hub::default();
        hub.publish("colour", json!("red"));
        let (sender, receiver) = channel();
        let id = hub.listen(sender);
        assert!(receiver.recv().unwrap().contains("red"));
        assert!(receiver.recv().unwrap().contains("ready"));
        hub.publish("colour", json!("red"));
        assert!(receiver.try_recv().is_err());
        hub.publish("colour", json!("blue"));
        assert!(receiver.recv().unwrap().contains("blue"));
        hub.forget(id);
        assert_eq!(hub.listener_count(), 0);
    }
}
