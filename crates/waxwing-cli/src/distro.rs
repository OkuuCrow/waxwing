//! Which Linux this is, and how to install things on it.

use std::fs;
use std::path::Path;

pub struct Distro {
    /// The full name, like "openSUSE Tumbleweed".
    pub name: String,
    /// One of: debian fedora arch opensuse void gentoo alpine nixos unknown
    pub family: &'static str,
    /// Old-style releases that don't have niri, like Leap.
    is_leap: bool,
    /// Systems where you can't just change /usr, like Silverblue or MicroOS.
    is_atomic: bool,
}

const NIRI_GUIDE: &str = "https://niri-wm.github.io/niri/Getting-Started.html";
const SATELLITE_PAGE: &str = "https://github.com/Supreeeme/xwayland-satellite";
const QUICKSHELL_GUIDE: &str = "https://quickshell.org/docs/v0.3.2/guide/install-setup/";

pub fn read() -> Distro {
    let text = fs::read_to_string("/etc/os-release").or_else(|_| fs::read_to_string("/usr/lib/os-release")).unwrap_or_default();
    let mut distro = from_os_release(&text);
    if Path::new("/run/ostree-booted").exists() {
        distro.is_atomic = true;
    }
    distro
}

/// Lines in this file look like ID=fedora or NAME="Fedora Linux".
fn from_os_release(text: &str) -> Distro {
    let read = |name: &str| {
        let line = text.lines().find_map(|line| line.strip_prefix(name)?.strip_prefix('='));
        line.unwrap_or("").trim_matches(['"', '\'']).to_string()
    };
    let id = read("ID");
    // ID_LIKE says what a smaller distro is based on, closest one first.
    let like = read("ID_LIKE");
    let family = std::iter::once(id.as_str()).chain(like.split(' ')).find_map(family_of).unwrap_or("unknown");
    Distro {
        name: if read("PRETTY_NAME").is_empty() { "an unknown Linux".to_string() } else { read("PRETTY_NAME") },
        family,
        is_leap: id == "opensuse-leap" || id == "sles",
        is_atomic: ["opensuse-microos", "opensuse-aeon", "opensuse-kalpa"].contains(&id.as_str()),
    }
}

fn family_of(id: &str) -> Option<&'static str> {
    if id.starts_with("opensuse") {
        return Some("opensuse");
    }
    match id {
        "debian" | "ubuntu" => Some("debian"),
        "fedora" | "rhel" | "centos" => Some("fedora"),
        "arch" | "archlinux" => Some("arch"),
        "suse" | "sles" => Some("opensuse"),
        "void" => Some("void"),
        "gentoo" => Some("gentoo"),
        "alpine" => Some("alpine"),
        "nixos" => Some("nixos"),
        _ => None,
    }
}

impl Distro {
    /// The command that installs something here.
    pub fn install(&self, thing: &str) -> String {
        if let Some(special) = self.special(thing) {
            return special;
        }
        let package = package(self.family, thing);
        if self.is_atomic && self.family == "fedora" {
            return format!("rpm-ostree install {package}   (then restart)");
        }
        if self.is_atomic && self.family == "opensuse" {
            return format!("sudo transactional-update pkg install {package}   (then restart)");
        }
        match self.family {
            "debian" => format!("sudo apt install {package}"),
            "fedora" => format!("sudo dnf install {package}"),
            "arch" => format!("sudo pacman -S {package}"),
            "opensuse" => format!("sudo zypper install {package}"),
            "void" => format!("sudo xbps-install -S {package}"),
            "gentoo" => format!("sudo emerge --ask {package}"),
            "alpine" => format!("doas apk add {package}"),
            "nixos" => format!("add this to configuration.nix, then run sudo nixos-rebuild switch:  {package}"),
            _ => format!("install {package} with your package manager"),
        }
    }

    /// Things that aren't in the normal package repositories.
    fn special(&self, thing: &str) -> Option<String> {
        let guide = |page: &str| Some(format!("{} has no package for this. Follow {page}", self.name));
        let guru = |package: &str| {
            Some(format!("sudo eselect repository enable guru && sudo emaint sync -r guru && sudo emerge --ask {package}"))
        };
        match (self.family, thing) {
            ("debian", "niri") => guide(NIRI_GUIDE),
            ("debian", "xwayland-satellite") => guide(SATELLITE_PAGE),
            ("opensuse", "niri") if self.is_leap => guide(NIRI_GUIDE),
            ("opensuse", "xwayland-satellite") if self.is_leap => guide(SATELLITE_PAGE),
            // Not every release has it, so say where else to look.
            ("opensuse", "quickshell") => Some(format!("sudo zypper install quickshell   (if it isn't found, use the repository from {QUICKSHELL_GUIDE})")),
            ("void" | "alpine", "quickshell") => guide(QUICKSHELL_GUIDE),
            // Fedora's own packages are older than what we need.
            ("fedora", "niri") if !self.is_atomic => Some("sudo dnf copr enable yalter/niri && sudo dnf install niri".to_string()),
            ("fedora", "quickshell") if !self.is_atomic => {
                Some("sudo dnf copr enable errornointernet/quickshell && sudo dnf install quickshell".to_string())
            }
            ("arch", "wvkbd") => Some("build wvkbd from the AUR".to_string()),
            ("gentoo", "wvkbd") => guide("https://git.sr.ht/~proycon/wvkbd"),
            ("gentoo", "niri") => guru("gui-wm/niri"),
            ("gentoo", "quickshell") => guru("gui-apps/quickshell"),
            ("gentoo", "xwayland-satellite") => guru("gui-apps/xwayland-satellite"),
            _ => None,
        }
    }

    /// The command that turns on a system service.
    pub fn enable(&self, service: &str) -> String {
        match self.family {
            "void" => format!("sudo ln -s /etc/sv/{service} /var/service/"),
            "alpine" => format!("doas rc-update add {0} default && doas rc-service {0} start", service.to_lowercase()),
            "gentoo" if !Path::new("/run/systemd/system").exists() => {
                format!("sudo rc-update add {service} default && sudo rc-service {service} start")
            }
            "nixos" => self.install(service),
            _ => format!("sudo systemctl enable --now {service}"),
        }
    }

    /// Makes the file that lets the lock screen check your password.
    pub fn make_pam_file(&self) -> String {
        // Every distro has its own shared file for this.
        let (login, account) = match self.family {
            "debian" | "opensuse" => ("common-auth", "common-account"),
            "alpine" => ("base-auth", "base-account"),
            "nixos" => return self.install("pam"),
            "unknown" => return "install Waxwing again, it comes with this file".to_string(),
            _ => ("system-auth", "system-auth"),
        };
        format!("printf 'auth include {login}\\naccount include {account}\\n' | sudo tee /etc/pam.d/waxwing")
    }
}

/// What a program is called on each distro. Most have the same name everywhere.
fn package<'a>(family: &str, thing: &'a str) -> &'a str {
    match (family, thing) {
        ("debian", "pipewire") => "pipewire pipewire-pulse wireplumber",
        ("debian", "polkit") => "polkitd",
        ("debian", "NetworkManager") => "network-manager",
        ("debian", "font") => "fonts-atkinson-hyperlegible-next",

        ("debian", "tesseract") => "tesseract-ocr",
        ("debian", "zbar") => "zbar-tools",
        ("opensuse", "tesseract") => "tesseract-ocr tesseract-ocr-traineddata-english",
        ("void", "tesseract") => "tesseract-ocr tesseract-ocr-eng",
        ("alpine", "tesseract") => "tesseract-ocr tesseract-ocr-data-eng",
        ("fedora", "ffmpeg") => "ffmpeg-free",
        ("fedora", "kdeconnect") => "kde-connect",
        ("opensuse", "kdeconnect") => "kdeconnect-kde",
        ("arch", "tesseract") => "tesseract tesseract-data-eng",

        ("fedora", "pipewire") => "pipewire pipewire-pulseaudio wireplumber",
        ("opensuse", "pipewire") => "pipewire pipewire-pulseaudio wireplumber",
        ("fedora", "font") => "atkinson-hyperlegible-next-fonts",

        ("arch", "pipewire") => "pipewire pipewire-pulse wireplumber",
        ("arch", "NetworkManager") => "networkmanager",
        ("arch", "wallpaper") => "awww",

        ("alpine", "pipewire") => "pipewire pipewire-pulse wireplumber",
        ("alpine", "NetworkManager") => "networkmanager networkmanager-wifi",

        // Gentoo wants to know the category too.
        ("gentoo", "portal-gtk") => "sys-apps/xdg-desktop-portal-gtk",
        ("gentoo", "portal-gnome") => "sys-apps/xdg-desktop-portal-gnome",
        ("gentoo", "nautilus") => "gnome-base/nautilus",
        ("gentoo", "pipewire") => "media-video/pipewire media-video/wireplumber",
        ("gentoo", "polkit") => "sys-auth/polkit",
        ("gentoo", "NetworkManager") => "net-misc/networkmanager",
        ("gentoo", "upower") => "sys-power/upower",
        ("gentoo", "wallpaper") => "gui-apps/swaybg",
        ("gentoo", "wl-clipboard") => "gui-apps/wl-clipboard",
        ("gentoo", "brightnessctl") => "app-misc/brightnessctl",
        ("gentoo", "qt6ct") => "gui-apps/qt6ct",
        ("gentoo", "gammastep") => "x11-misc/gammastep",
        ("gentoo", "ddcutil") => "app-misc/ddcutil",
        ("gentoo", "slurp") => "gui-apps/slurp",
        ("gentoo", "grim") => "gui-apps/grim",
        ("gentoo", "wf-recorder") => "gui-apps/wf-recorder",
        ("gentoo", "ffmpeg") => "media-video/ffmpeg",
        ("gentoo", "tesseract") => "app-text/tesseract",
        ("gentoo", "zbar") => "media-gfx/zbar",
        ("gentoo", "udisks2") => "sys-fs/udisks",
        ("gentoo", "kdeconnect") => "kde-misc/kdeconnect",

        // On NixOS these are settings, not packages.
        ("nixos", "niri") => "programs.niri.enable = true;",
        ("nixos", "portal-gtk") => "xdg.portal.extraPortals = [ pkgs.xdg-desktop-portal-gtk ];",
        ("nixos", "portal-gnome") => "xdg.portal.extraPortals = [ pkgs.xdg-desktop-portal-gnome ];",
        ("nixos", "pipewire") => "services.pipewire = { enable = true; pulse.enable = true; };",
        ("nixos", "polkit") => "security.polkit.enable = true;",
        ("nixos", "NetworkManager") => "networking.networkmanager.enable = true;",
        ("nixos", "upower") => "services.upower.enable = true;",
        ("nixos", "pam") => "security.pam.services.waxwing = {};",
        ("nixos", "ddcutil") => "hardware.i2c.enable = true; environment.systemPackages = [ pkgs.ddcutil ];",
        ("nixos", "font") => "fonts.packages = [ pkgs.atkinson-hyperlegible-next ];",
        ("nixos", "qt6ct") => "environment.systemPackages = [ pkgs.qt6Packages.qt6ct ];",
        ("nixos", "quickshell") => "environment.systemPackages = [ pkgs.quickshell ];",
        ("nixos", "xwayland-satellite") => "environment.systemPackages = [ pkgs.xwayland-satellite ];",
        ("nixos", "nautilus") => "environment.systemPackages = [ pkgs.nautilus ];",
        ("nixos", "wallpaper") => "environment.systemPackages = [ pkgs.swaybg ];",
        ("nixos", "wl-clipboard") => "environment.systemPackages = [ pkgs.wl-clipboard ];",
        ("nixos", "brightnessctl") => "environment.systemPackages = [ pkgs.brightnessctl ];",
        ("nixos", "gammastep") => "environment.systemPackages = [ pkgs.gammastep ];",

        ("nixos", "udisks2") => "services.udisks2.enable = true;",
        ("nixos", "kdeconnect") => "programs.kdeconnect.enable = true;",
        ("nixos", "slurp") => "environment.systemPackages = [ pkgs.slurp ];",
        ("nixos", "grim") => "environment.systemPackages = [ pkgs.grim ];",
        ("nixos", "wf-recorder") => "environment.systemPackages = [ pkgs.wf-recorder ];",
        ("nixos", "ffmpeg") => "environment.systemPackages = [ pkgs.ffmpeg ];",
        ("nixos", "tesseract") => "environment.systemPackages = [ pkgs.tesseract ];",
        ("nixos", "zbar") => "environment.systemPackages = [ pkgs.zbar ];",
        ("nixos", "wvkbd") => "environment.systemPackages = [ pkgs.wvkbd ];",

        (_, "portal-gtk") => "xdg-desktop-portal-gtk",
        (_, "portal-gnome") => "xdg-desktop-portal-gnome",
        (_, "pipewire") => "pipewire wireplumber",
        (_, "wallpaper") => "swaybg",
        (_, "font") => "the Atkinson Hyperlegible Next font",
        (_, other) => other,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn distro(text: &str) -> Distro {
        from_os_release(text)
    }

    #[test]
    fn distros_are_recognised() {
        assert_eq!(distro("ID=debian\n").family, "debian");
        assert_eq!(distro("PRETTY_NAME=\"Linux Mint 22\"\nID=linuxmint\nID_LIKE=\"ubuntu debian\"\n").family, "debian");
        assert_eq!(distro("ID=\"opensuse-tumbleweed\"\nID_LIKE=\"opensuse suse\"\n").family, "opensuse");
        assert_eq!(distro("ID=nobara\nID_LIKE=\"rhel centos fedora\"\n").family, "fedora");
        assert_eq!(distro("ID=cachyos\nID_LIKE=arch\n").family, "arch");
        for name in ["void", "gentoo", "alpine", "nixos"] {
            assert_eq!(distro(&format!("ID=\"{name}\"")).family, name);
        }
        assert_eq!(distro("ID=haiku").family, "unknown");
        assert_eq!(distro("").family, "unknown");
        assert_eq!(distro("NAME=x\nPRETTY_NAME='Fedora Linux 44'").name, "Fedora Linux 44");
    }

    #[test]
    fn install_commands() {
        assert_eq!(distro("ID=ubuntu").install("NetworkManager"), "sudo apt install network-manager");
        assert_eq!(distro("ID=fedora").install("wl-clipboard"), "sudo dnf install wl-clipboard");
        assert_eq!(distro("ID=arch").install("wallpaper"), "sudo pacman -S awww");
        assert_eq!(distro("ID=opensuse-tumbleweed").install("niri"), "sudo zypper install niri");
        assert_eq!(distro("ID=void").install("portal-gtk"), "sudo xbps-install -S xdg-desktop-portal-gtk");
        assert_eq!(distro("ID=gentoo").install("upower"), "sudo emerge --ask sys-power/upower");
        assert_eq!(distro("ID=alpine").install("swaybg"), "doas apk add swaybg");
        assert!(distro("ID=nixos").install("polkit").contains("security.polkit.enable"));
        assert!(distro("ID=opensuse-microos").install("upower").starts_with("sudo transactional-update"));
    }

    #[test]
    fn missing_packages_get_a_link() {
        for text in ["ID=debian", "ID=opensuse-leap"] {
            assert!(distro(text).install("niri").contains("https://"), "{text}");
        }
        assert!(distro("ID=gentoo").install("niri").contains("guru"));
        assert!(distro("ID=fedora").install("niri").contains("copr"));
    }

    #[test]
    fn password_files() {
        assert!(distro("ID=opensuse-tumbleweed").make_pam_file().contains("common-auth"));
        assert!(distro("ID=arch").make_pam_file().contains("system-auth"));
        assert!(distro("ID=alpine").make_pam_file().contains("base-auth"));
        assert!(distro("ID=nixos").make_pam_file().contains("security.pam.services"));
    }
}
