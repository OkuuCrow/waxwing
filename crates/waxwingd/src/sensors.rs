//! Reads CPU, GPU, RAM, disk, network and fan numbers from the kernel.
//!
//! All the paths start from a "root" folder so the tests can use saved copies
//! of /proc and /sys from other machines.

use crate::util::{read_number, read_trim};
use serde_json::{json, Value};
use std::collections::HashMap;
use std::fs;
use std::path::{Path, PathBuf};
use std::time::Instant;

#[derive(Default)]
pub struct Sensors {
    root: PathBuf,
    last_cpu: Vec<(f64, f64)>,
    last_net: Option<(Instant, f64, f64)>,
    last_disk: Option<(Instant, f64, f64)>,
    last_intel: Option<(Instant, HashMap<String, f64>)>,
    last_processes: HashMap<u32, f64>,
    last_process_time: Option<Instant>,
    nvidia: Option<nvidia::Nvidia>,
    nvidia_checked: bool,
}

impl Sensors {
    pub fn new(root: &str) -> Sensors {
        Sensors { root: PathBuf::from(root), ..Default::default() }
    }

    fn path(&self, rest: &str) -> PathBuf {
        self.root.join(rest)
    }

    /// Takes one reading of everything the bar needs. "full" adds the slower
    /// things that only the system panel shows.
    pub fn read(&mut self, full: bool) -> Value {
        let mut result = json!({
            "cpu": self.cpu(),
            "ram": self.ram(),
            "gpus": self.gpus(),
            "net": self.net(),
        });
        if full {
            result["disk_activity"] = self.disk_activity();
            result["fans"] = json!(self.fans());
            result["pressure"] = self.pressure();
            result["power_watts"] = json!(self.battery_watts());
            result["load"] = json!(fs::read_to_string(self.path("proc/loadavg")).ok().and_then(|text| {
                text.split(' ').next().and_then(|first| first.parse::<f64>().ok())
            }));
            result["uptime"] = json!(fs::read_to_string(self.path("proc/uptime")).ok().and_then(|text| {
                text.split(' ').next().and_then(|first| first.parse::<f64>().ok())
            }));
        }
        result
    }

    // ------------------------------------------------------------------- CPU

    fn cpu(&mut self) -> Value {
        let text = fs::read_to_string(self.path("proc/stat")).unwrap_or_default();
        // The numbers only ever go up, so we compare with last time.
        let mut current = Vec::new();
        for line in text.lines().filter(|line| line.starts_with("cpu")) {
            let numbers: Vec<f64> = line.split_whitespace().skip(1).filter_map(|n| n.parse().ok()).collect();
            if numbers.len() < 5 {
                continue;
            }
            // The first 8 are the real ones. The rest are already counted in them.
            let total: f64 = numbers.iter().take(8).sum();
            let idle = numbers[3] + numbers[4];
            current.push((total, idle));
        }
        let mut percents = Vec::new();
        for (i, (total, idle)) in current.iter().enumerate() {
            let (old_total, old_idle) = self.last_cpu.get(i).copied().unwrap_or((0.0, 0.0));
            let time = total - old_total;
            let busy = if time > 0.0 { 100.0 * (1.0 - (idle - old_idle) / time) } else { 0.0 };
            percents.push(busy.clamp(0.0, 100.0).round());
        }
        self.last_cpu = current;

        let name = fs::read_to_string(self.path("proc/cpuinfo")).ok().and_then(|text| {
            text.lines().find(|line| line.starts_with("model name")).and_then(|line| line.split(':').nth(1)).map(|n| n.trim().to_string())
        });
        json!({
            "name": name,
            "use": percents.first(),
            "cores": percents.get(1..).unwrap_or(&[]),
            "temp": self.cpu_temp(),
        })
    }

    /// Finds a sensor by its name, because the hwmon numbers change every boot.
    fn hwmon(&self, wanted: &[&str]) -> Vec<PathBuf> {
        let mut found = Vec::new();
        for name in wanted {
            for folder in list(&self.path("sys/class/hwmon")) {
                if read_trim(&folder.join("name")).as_deref() == Some(name) {
                    found.push(folder);
                }
            }
        }
        found
    }

    /// Looks for a temperature with one of these labels, or the first one.
    fn labelled_temp(folder: &Path, labels: &[&str]) -> Option<f64> {
        for label in labels {
            for number in 1..=12 {
                if read_trim(&folder.join(format!("temp{number}_label"))).as_deref() == Some(label) {
                    return temp_at(&folder.join(format!("temp{number}_input")));
                }
            }
        }
        temp_at(&folder.join("temp1_input"))
    }

    fn cpu_temp(&self) -> Option<f64> {
        for folder in self.hwmon(&["k10temp", "zenpower", "coretemp"]) {
            let temp = Self::labelled_temp(&folder, &["Tdie", "Tctl", "Package id 0"]);
            if temp.is_some() {
                return temp;
            }
        }
        // ARM boards and some old machines use thermal zones.
        for zone in list(&self.path("sys/class/thermal")) {
            let kind = read_trim(&zone.join("type")).unwrap_or_default();
            if kind.contains("cpu") || kind == "x86_pkg_temp" || kind == "soc_thermal" {
                return temp_at(&zone.join("temp"));
            }
        }
        None
    }

    // ------------------------------------------------------------------- RAM

    fn ram(&self) -> Value {
        let text = fs::read_to_string(self.path("proc/meminfo")).unwrap_or_default();
        let read = |name: &str| -> f64 {
            text.lines()
                .find(|line| line.starts_with(name))
                .and_then(|line| line.split_whitespace().nth(1))
                .and_then(|number| number.parse::<f64>().ok())
                .unwrap_or(0.0)
                * 1024.0
        };
        let (total, free) = (read("MemTotal:"), read("MemAvailable:"));

        // zram is swap that's really compressed memory, so show it on its own.
        let mut zram = 0.0;
        for disk in list(&self.path("sys/block")) {
            if disk.file_name().is_some_and(|n| n.to_string_lossy().starts_with("zram")) {
                let stats = read_trim(&disk.join("mm_stat")).unwrap_or_default();
                zram += stats.split_whitespace().nth(2).and_then(|n| n.parse::<f64>().ok()).unwrap_or(0.0);
            }
        }

        // DDR5 sticks have a sensor. Most DDR4 sticks and laptops don't.
        let temps: Vec<f64> = self
            .hwmon(&["spd5118", "jc42"])
            .iter()
            .filter_map(|folder| temp_at(&folder.join("temp1_input")))
            .collect();
        let hottest = temps.iter().copied().reduce(f64::max);

        json!({
            "total": total,
            "used": total - free,
            "use": if total > 0.0 { (100.0 * (total - free) / total).round() } else { 0.0 },
            "swap_total": read("SwapTotal:"),
            "swap_used": read("SwapTotal:") - read("SwapFree:"),
            "zram": zram,
            "temp": hottest,
        })
    }

    // ------------------------------------------------------------------- GPU

    fn gpus(&mut self) -> Vec<Value> {
        let mut found = Vec::new();
        for card in list(&self.path("sys/class/drm")) {
            // We want card0 and card1, not card0-HDMI-A-1.
            let name = card.file_name().unwrap_or_default().to_string_lossy().to_string();
            if !name.starts_with("card") || name.contains('-') {
                continue;
            }
            let device = card.join("device");
            let vendor = read_trim(&device.join("vendor")).unwrap_or_default();
            // Reading a sleeping GPU's sensors wakes it up and wastes battery,
            // so check first. This one file is safe to read.
            let asleep = read_trim(&device.join("power/runtime_status")).as_deref() == Some("suspended");

            let gpu = match vendor.as_str() {
                _ if asleep => json!({ "asleep": true, "name": maker(&vendor) }),
                "0x1002" => self.amd(&device),
                "0x10de" => self.nvidia_gpu(&device),
                "0x8086" => self.intel(&device),
                _ => continue,
            };
            found.push(gpu);
        }
        found
    }

    fn amd(&self, device: &Path) -> Value {
        let hwmon = list(&device.join("hwmon")).into_iter().next();
        json!({
            "name": "AMD",
            "use": read_number(&device.join("gpu_busy_percent")),
            "memory_used": read_number(&device.join("mem_info_vram_used")),
            "memory_total": read_number(&device.join("mem_info_vram_total")),
            "temp": hwmon.as_ref().and_then(|folder| Self::labelled_temp(folder, &["edge"])),
            "watts": hwmon.as_ref().and_then(|folder| {
                read_number(&folder.join("power1_average")).or(read_number(&folder.join("power1_input")))
            }).map(|micro| (micro / 1_000_000.0).round()),
        })
    }

    fn nvidia_gpu(&mut self, device: &Path) -> Value {
        // Only try to load the driver's library once.
        if !self.nvidia_checked {
            self.nvidia_checked = true;
            self.nvidia = nvidia::Nvidia::load();
        }
        // The folder name is the PCI address, which is how NVML finds the card.
        let address = fs::canonicalize(device).ok().and_then(|p| p.file_name().map(|n| n.to_string_lossy().to_string()));
        match (&self.nvidia, address) {
            (Some(library), Some(address)) => library.read(&address).unwrap_or(json!({ "name": "NVIDIA" })),
            _ => json!({ "name": "NVIDIA", "note": "The NVIDIA driver isn't loaded, so there are no readings." }),
        }
    }

    fn intel(&mut self, device: &Path) -> Value {
        // Intel tells each program how long it kept the GPU busy, so add up
        // all the programs we're allowed to look at (only the user's own).
        let address = fs::canonicalize(device).ok().and_then(|p| p.file_name().map(|n| n.to_string_lossy().to_string())).unwrap_or_default();
        let busy = self.intel_busy_time(&address);
        let mut percent = None;
        if let Some((when, old)) = &self.last_intel {
            let time = when.elapsed().as_nanos() as f64;
            // Use the busiest engine. Programs that just closed don't count.
            let mut most: f64 = 0.0;
            for (engine, now) in &busy {
                let before = old.get(engine).copied().unwrap_or(*now);
                most = most.max(100.0 * (now - before).max(0.0) / time);
            }
            percent = Some(most.min(100.0).round());
        }
        self.last_intel = Some((Instant::now(), busy));

        // Arc cards have their own sensor. Built-in graphics share the CPU's.
        let own_temp = list(&device.join("hwmon")).into_iter().find_map(|folder| temp_at(&folder.join("temp1_input")).or(temp_at(&folder.join("temp2_input"))));
        json!({
            "name": "Intel",
            "use": percent,
            "temp": own_temp,
            "your_apps_only": true,
            "shares_cpu_sensor": own_temp.is_none(),
        })
    }

    fn intel_busy_time(&self, address: &str) -> HashMap<String, f64> {
        let mut total: HashMap<String, f64> = HashMap::new();
        let mut seen: HashMap<String, bool> = HashMap::new();
        for process in list(&self.path("proc")) {
            let is_process = process.file_name().is_some_and(|n| n.to_string_lossy().chars().all(|c| c.is_ascii_digit()));
            if !is_process {
                continue;
            }
            for file in list(&process.join("fd")) {
                // Only open files that point at the graphics card matter.
                let target = fs::read_link(&file).unwrap_or_default();
                if !target.starts_with("/dev/dri") {
                    continue;
                }
                let info = process.join("fdinfo").join(file.file_name().unwrap_or_default());
                let text = fs::read_to_string(info).unwrap_or_default();
                let field = |name: &str| text.lines().find_map(|line| line.strip_prefix(name)).map(|v| v.trim().to_string());
                if field("drm-pdev:").as_deref() != Some(address) {
                    continue;
                }
                // The same client can show up twice, so count each one once.
                let client = field("drm-client-id:").unwrap_or_default();
                if seen.insert(client, true).is_some() {
                    continue;
                }
                for line in text.lines() {
                    if let Some((name, value)) = line.split_once(':') {
                        if name.starts_with("drm-engine-") && !name.starts_with("drm-engine-capacity") {
                            let time = value.trim().trim_end_matches(" ns").parse::<f64>().unwrap_or(0.0);
                            *total.entry(name.to_string()).or_default() += time;
                        }
                    }
                }
            }
        }
        total
    }

    // --------------------------------------------------------- everything else

    fn net(&mut self) -> Value {
        let text = fs::read_to_string(self.path("proc/net/dev")).unwrap_or_default();
        let (mut down, mut up) = (0.0, 0.0);
        for line in text.lines().skip(2) {
            let Some((name, rest)) = line.split_once(':') else { continue };
            let name = name.trim();
            // Skip ones that aren't real network cards.
            if name == "lo" || name.starts_with("veth") || name.starts_with("docker") || name.starts_with("br-") || name.starts_with("virbr") {
                continue;
            }
            let numbers: Vec<f64> = rest.split_whitespace().filter_map(|n| n.parse().ok()).collect();
            down += numbers.first().unwrap_or(&0.0);
            up += numbers.get(8).unwrap_or(&0.0);
        }
        let (down_speed, up_speed) = speed(&mut self.last_net, down, up);
        json!({ "down": down_speed, "up": up_speed })
    }

    fn disk_activity(&mut self) -> Value {
        let text = fs::read_to_string(self.path("proc/diskstats")).unwrap_or_default();
        let (mut read, mut written) = (0.0, 0.0);
        for line in text.lines() {
            let parts: Vec<&str> = line.split_whitespace().collect();
            let Some(name) = parts.get(2) else { continue };
            // Whole disks have a folder in /sys/block. Partitions don't.
            if name.starts_with("loop") || name.starts_with("zram") || name.starts_with("dm-") || !self.path("sys/block").join(name).exists() {
                continue;
            }
            // The kernel counts in sectors of 512 bytes.
            read += parts.get(5).and_then(|n| n.parse::<f64>().ok()).unwrap_or(0.0) * 512.0;
            written += parts.get(9).and_then(|n| n.parse::<f64>().ok()).unwrap_or(0.0) * 512.0;
        }
        let (read_speed, write_speed) = speed(&mut self.last_disk, read, written);
        json!({ "read": read_speed, "write": write_speed })
    }

    fn fans(&self) -> Vec<Value> {
        let mut fans = Vec::new();
        for folder in list(&self.path("sys/class/hwmon")) {
            for number in 1..=8 {
                if let Some(speed) = read_number(&folder.join(format!("fan{number}_input"))) {
                    let label = read_trim(&folder.join(format!("fan{number}_label"))).unwrap_or(format!("Fan {number}"));
                    fans.push(json!({ "name": label, "rpm": speed }));
                }
            }
        }
        fans
    }

    /// How long programs had to wait for something, as a percent.
    fn pressure(&self) -> Value {
        let read = |name: &str| -> Option<f64> {
            let text = fs::read_to_string(self.path("proc/pressure").join(name)).ok()?;
            let part = text.split_whitespace().find_map(|word| word.strip_prefix("avg10="))?;
            part.parse().ok()
        };
        json!({ "cpu": read("cpu"), "memory": read("memory"), "disk": read("io") })
    }

    fn battery_watts(&self) -> Option<f64> {
        for folder in list(&self.path("sys/class/power_supply")) {
            if read_trim(&folder.join("type")).as_deref() != Some("Battery") {
                continue;
            }
            if let Some(power) = read_number(&folder.join("power_now")) {
                return Some((power / 100_000.0).round() / 10.0);
            }
            // Some batteries give current and voltage. Watts = amps x volts.
            let current = read_number(&folder.join("current_now"))?;
            let voltage = read_number(&folder.join("voltage_now"))?;
            return Some((current * voltage / 1e11).round() / 10.0);
        }
        None
    }

    /// The programs using the most CPU and memory.
    pub fn top_processes(&mut self, count: usize) -> Vec<Value> {
        let mut now = HashMap::new();
        let mut all = Vec::new();
        let time = self.last_process_time.map(|t| t.elapsed().as_secs_f64()).unwrap_or(0.0);
        for folder in list(&self.path("proc")) {
            let Some(pid) = folder.file_name().and_then(|n| n.to_string_lossy().parse::<u32>().ok()) else { continue };
            let Ok(stat) = fs::read_to_string(folder.join("stat")) else { continue };
            // The name is in brackets and can have spaces, so split after the last one.
            let Some((start, rest)) = stat.rsplit_once(')') else { continue };
            let name = start.split_once('(').map(|(_, n)| n).unwrap_or("").to_string();
            let parts: Vec<&str> = rest.split_whitespace().collect();
            let number = |i: usize| parts.get(i).and_then(|n| n.parse::<f64>().ok()).unwrap_or(0.0);
            let ticks = number(11) + number(12);
            let memory = number(21) * 4096.0;
            now.insert(pid, ticks);
            let before = self.last_processes.get(&pid).copied().unwrap_or(ticks);
            // The kernel counts 100 ticks a second, so this comes out as percent.
            let percent = if time > 0.1 { (ticks - before) / time } else { 0.0 };
            if memory > 0.0 {
                all.push((pid, name, percent, memory));
            }
        }
        self.last_processes = now;
        self.last_process_time = Some(Instant::now());
        // Half a gigabyte counts about as much as 5% CPU.
        let score = |item: &(u32, String, f64, f64)| item.2 + item.3 / 1e8;
        all.sort_by(|a, b| score(b).total_cmp(&score(a)));
        all.truncate(count);
        all.into_iter()
            .map(|(pid, name, percent, memory)| json!({ "pid": pid, "name": name, "cpu": (percent * 10.0).round() / 10.0, "memory": memory }))
            .collect()
    }
}

/// How full each disk is.
pub fn disk_use() -> Vec<Value> {
    // Ask df, since the standard library can't read free space.
    let text = crate::util::output_of("df", &["-B1", "--output=target,size,used,fstype", "-x", "tmpfs", "-x", "devtmpfs", "-x", "squashfs", "-x", "overlay", "-x", "efivarfs"]).unwrap_or_default();
    let mut disks: Vec<Value> = Vec::new();
    for line in text.lines().skip(1) {
        let parts: Vec<&str> = line.split_whitespace().collect();
        if parts.len() < 4 {
            continue;
        }
        let (place, size, used) = (parts[0], parts[1].parse::<f64>().unwrap_or(0.0), parts[2].parse::<f64>().unwrap_or(0.0));
        // Network and program-made folders aren't disks in this computer.
        let kind = parts[3];
        if kind.starts_with("fuse") && kind != "fuseblk" || kind.starts_with("nfs") || kind == "cifs" {
            continue;
        }
        // Btrfs lists the same disk many times, so keep one of each size.
        if size < 1e9 || place.starts_with("/boot") || disks.iter().any(|d| d["total"] == size) {
            continue;
        }
        disks.push(json!({ "place": place, "total": size, "used": used }));
    }
    disks
}

/// Bytes per second since last time.
fn speed(last: &mut Option<(Instant, f64, f64)>, one: f64, two: f64) -> (f64, f64) {
    let result = match last {
        Some((when, old_one, old_two)) => {
            let time = when.elapsed().as_secs_f64().max(0.001);
            (((one - *old_one) / time).max(0.0).round(), ((two - *old_two) / time).max(0.0).round())
        }
        None => (0.0, 0.0),
    };
    *last = Some((Instant::now(), one, two));
    result
}

/// Everything in a folder, sorted so the order is always the same.
fn list(folder: &Path) -> Vec<PathBuf> {
    let mut items: Vec<PathBuf> = fs::read_dir(folder).map(|entries| entries.flatten().map(|e| e.path()).collect()).unwrap_or_default();
    items.sort();
    items
}

/// The kernel gives thousandths of a degree. Ignore silly numbers.
fn temp_at(path: &Path) -> Option<f64> {
    let temp = (read_number(path)? / 1000.0).round();
    if temp > 0.0 && temp < 150.0 { Some(temp) } else { None }
}

fn maker(vendor: &str) -> &'static str {
    match vendor {
        "0x1002" => "AMD",
        "0x10de" => "NVIDIA",
        "0x8086" => "Intel",
        _ => "GPU",
    }
}

/// Talks to NVIDIA's own library (NVML). It's loaded while running, so
/// Waxwing still works on computers that don't have it.
mod nvidia {
    use libloading::{Library, Symbol};
    use serde_json::{json, Value};
    use std::ffi::{c_char, c_int, c_uint, c_void, CString};

    pub struct Nvidia {
        library: Library,
    }

    #[repr(C)]
    #[derive(Default)]
    struct Use {
        gpu: c_uint,
        memory: c_uint,
    }

    #[repr(C)]
    #[derive(Default)]
    struct Memory {
        total: u64,
        free: u64,
        used: u64,
    }

    type Device = *mut c_void;

    impl Nvidia {
        pub fn load() -> Option<Nvidia> {
            // "unsafe" because Rust can't check code from another library.
            unsafe {
                let library = Library::new("libnvidia-ml.so.1").ok()?;
                let init: Symbol<unsafe extern "C" fn() -> c_int> = library.get(b"nvmlInit_v2\0").ok()?;
                if init() != 0 {
                    return None;
                }
                Some(Nvidia { library })
            }
        }

        pub fn read(&self, address: &str) -> Option<Value> {
            unsafe {
                let find: Symbol<unsafe extern "C" fn(*const c_char, *mut Device) -> c_int> =
                    self.library.get(b"nvmlDeviceGetHandleByPciBusId_v2\0").ok()?;
                let address = CString::new(address).ok()?;
                let mut device: Device = std::ptr::null_mut();
                if find(address.as_ptr(), &mut device) != 0 {
                    return None;
                }

                let mut result = json!({ "name": "NVIDIA" });
                if let Ok(get) = self.library.get::<unsafe extern "C" fn(Device, *mut Use) -> c_int>(b"nvmlDeviceGetUtilizationRates\0") {
                    let mut usage = Use::default();
                    if get(device, &mut usage) == 0 {
                        result["use"] = json!(usage.gpu);
                    }
                }
                if let Ok(get) = self.library.get::<unsafe extern "C" fn(Device, c_int, *mut c_uint) -> c_int>(b"nvmlDeviceGetTemperature\0") {
                    let mut temp = 0;
                    if get(device, 0, &mut temp) == 0 {
                        result["temp"] = json!(temp);
                    }
                }
                if let Ok(get) = self.library.get::<unsafe extern "C" fn(Device, *mut Memory) -> c_int>(b"nvmlDeviceGetMemoryInfo\0") {
                    let mut memory = Memory::default();
                    if get(device, &mut memory) == 0 {
                        result["memory_used"] = json!(memory.used);
                        result["memory_total"] = json!(memory.total);
                    }
                }
                if let Ok(get) = self.library.get::<unsafe extern "C" fn(Device, *mut c_uint) -> c_int>(b"nvmlDeviceGetPowerUsage\0") {
                    let mut milliwatts = 0;
                    if get(device, &mut milliwatts) == 0 {
                        result["watts"] = json!(milliwatts / 1000);
                    }
                }
                if let Ok(get) = self.library.get::<unsafe extern "C" fn(Device, *mut c_char, c_uint) -> c_int>(b"nvmlDeviceGetName\0") {
                    let mut name = [0u8; 96];
                    if get(device, name.as_mut_ptr() as *mut c_char, 96) == 0 {
                        let end = name.iter().position(|c| *c == 0).unwrap_or(96);
                        result["model"] = json!(String::from_utf8_lossy(&name[..end]));
                    }
                }
                Some(result)
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn fixture(name: &str) -> Sensors {
        let folder = format!("{}/../../tests/fixtures/{name}", env!("CARGO_MANIFEST_DIR"));
        Sensors::new(&folder)
    }

    #[test]
    fn amd_desktop() {
        let mut sensors = fixture("amd-desktop");
        let data = sensors.read(true);
        assert_eq!(data["cpu"]["temp"], 54.0);
        assert_eq!(data["ram"]["temp"], 44.0);
        assert_eq!(data["ram"]["use"], 29.0);
        assert_eq!(data["gpus"][0]["use"], 7.0);
        assert_eq!(data["gpus"][0]["temp"], 41.0);
        assert_eq!(data["fans"][0]["rpm"], 1180.0);
    }

    #[test]
    fn a_sleeping_nvidia_card_is_left_alone() {
        let mut sensors = fixture("hybrid-laptop");
        let data = sensors.read(false);
        assert_eq!(data["cpu"]["temp"], 47.0);
        assert_eq!(data["ram"]["temp"], Value::Null);
        assert_eq!(data["gpus"][0]["shares_cpu_sensor"], true);
        assert_eq!(data["gpus"][1]["asleep"], true);
        assert!(!sensors.nvidia_checked, "the driver should not have been loaded");
    }

    #[test]
    fn nothing_at_all_does_not_crash() {
        let mut sensors = Sensors::new("/this/folder/is/not/real");
        let data = sensors.read(true);
        assert_eq!(data["cpu"]["temp"], Value::Null);
        assert_eq!(data["gpus"].as_array().unwrap().len(), 0);
    }

    #[test]
    fn cpu_use_is_the_change_since_last_time() {
        let mut sensors = fixture("amd-desktop");
        // Pretend the last reading was 200 ticks ago with 150 of them idle.
        sensors.read(false);
        let (total, idle) = sensors.last_cpu[0];
        sensors.last_cpu[0] = (total - 200.0, idle - 150.0);
        assert_eq!(sensors.cpu()["use"], 25.0);
    }
}
