# What Waxwing needs, and why

Every program Waxwing uses is on this page. If you find one that isn't, that's
a bug.

**Required** means Waxwing doesn't start or loses something basic without it.
**Optional** means one feature is hidden or stops working, and the rest is fine.
`waxwing doctor` checks what you have.

## Required

| What | Why |
|---|---|
| niri 26.04 or newer | Puts windows on the screen. 26.12 is better: tapping Super opens the overview only there. |
| Quickshell 0.3 or newer | Draws the bar, panels, lock screen and Settings. Version 0.3 added the password dialog and network parts that we use. |
| Qt 6 with QtQuick and SVG | Quickshell is built on it. The icons are SVG files. |
| PAM | Checks your password on the lock screen. Every normal distro has it. |
| D-Bus | How programs talk to each other. Also used to clean up at logout. |
| wl-clipboard | Clipboard history. |
| WirePlumber | Volume keys, through its `wpctl` command. |
| gsettings (part of GLib) | Tells apps if you want light or dark. |
| xdg-utils | Opens files and links with the right app. |

## Optional

| What | Why |
|---|---|
| xwayland-satellite 0.7 or newer | Steam, Discord and other X11 apps. niri starts it by itself. |
| xdg-desktop-portal-gnome | Screen sharing. |
| xdg-desktop-portal-gtk | Everything else apps ask the desktop for, like notifications from Flatpaks. |
| Nautilus | The "Open file" window in many apps comes from it. |
| gnome-keyring | Apps save passwords in it. |
| gnome-control-center | Shortcuts that apps want to use everywhere (global shortcuts). |
| foot, or another terminal | The default terminal. You can pick another in Settings. |
| brightnessctl | Screen brightness on laptops. |
| ddcutil | Brightness of external monitors. |
| gammastep | Warmer colours at night. |
| curl | Online calendars, the forecast, and cursors and icons from the KDE Store. Not used until you turn one on. |
| cava | Bars that dance to the music. The package is called `cava` on Debian and Ubuntu. We didn't check the names on other distros. |
| unzip | Cursor and icon themes that come as a .zip. |
| tar | Backups, and cursor and icon themes. Every distro has it already. |
| NetworkManager | The Wi-Fi list. |
| BlueZ | The Bluetooth list. |
| UPower | Battery level. |
| power-profiles-daemon, or tuned-ppd | Power saver and performance modes. |
| pipewire-pulse | Sound in most apps. |
| polkit | Asks for your password when an app needs it. |
| swaybg, awww or swww | Only if you want one of them to show the wallpaper instead of Waxwing. |
| slurp | Picking an area to record or read. |
| grim | Reading text and QR codes on the screen. |
| wf-recorder | Recording the screen. |
| ffmpeg | Turning a recording into a GIF. |
| tesseract | Copying text from the screen. Each language is its own package. |
| zbar | Reading QR codes. |
| udisks2 | Opening and ejecting USB sticks. |
| KDE Connect | Your phone. |
| wvkbd or squeekboard | The on-screen keyboard. |
| greetd | Only for [our login screen](login-screen.md). |
| qt6ct | Wallpaper colours and your icon theme in Qt apps. |
| Qt image formats | Wallpapers in WebP format. |
| NVIDIA driver | GPU readings on NVIDIA cards. We look for it while running, so the package doesn't need it. |

## Names on each distro

"-" means the distro doesn't have it.

| | Debian, Ubuntu | Fedora | openSUSE | Arch | Void | Gentoo | Alpine |
|---|---|---|---|---|---|---|---|
| niri | - | `niri` | `niri` (not Leap) | `niri` | `niri` | `gui-wm/niri` (GURU) | `niri` |
| Quickshell | `quickshell` | `quickshell`, too old, use a COPR | `quickshell`, see below | `quickshell` | `quickshell` | `gui-apps/quickshell` (GURU) | - |
| QtQuick | `qml6-module-qtquick` and `-controls` `-effects` `-layouts` `-shapes` `-templates` `-window` | `qt6-qtdeclarative` | `qt6-declarative-imports` | `qt6-declarative` | `qt6-declarative` | `dev-qt/qtdeclarative` | `qt6-qtdeclarative` |
| Qt SVG | `qt6-svg-plugins` | `qt6-qtsvg` | `libQt6Svg6` | `qt6-svg` | `qt6-svg` | `dev-qt/qtsvg` | `qt6-qtsvg` |
| Qt image formats | `qt6-image-formats-plugins` | `qt6-qtimageformats` | `qt6-imageformats` | `qt6-imageformats` | `qt6-imageformats` | `dev-qt/qtimageformats` | `qt6-qtimageformats` |
| wallpaper | `swaybg` | `swaybg` | `swaybg` | `swaybg` or `awww` | `swaybg` or `awww` | `gui-apps/swaybg` | `swaybg` or `awww` |
| wl-clipboard | `wl-clipboard` | `wl-clipboard` | `wl-clipboard` | `wl-clipboard` | `wl-clipboard` | `gui-apps/wl-clipboard` | `wl-clipboard` |
| WirePlumber | `wireplumber` | `wireplumber` | `wireplumber` | `wireplumber` | `wireplumber` | `media-video/wireplumber` | `wireplumber` |
| gsettings | `libglib2.0-bin` | `glib2` | `glib2-tools` | `glib2` | `glib` | `dev-libs/glib` | `glib` |
| D-Bus tools | `dbus-user-session` | `dbus-tools` | `dbus-1` | `dbus` | `dbus` | `sys-apps/dbus` | `dbus` |
| xdg-utils | `xdg-utils` | `xdg-utils` | `xdg-utils` | `xdg-utils` | `xdg-utils` | `x11-misc/xdg-utils` | `xdg-utils` |
| xwayland-satellite | - | `xwayland-satellite` | `xwayland-satellite` (not Leap) | `xwayland-satellite` | `xwayland-satellite` | `gui-apps/xwayland-satellite` (GURU) | `xwayland-satellite` |
| foot | `foot` | `foot` | `foot` | `foot` | `foot` | `gui-terms/foot` | `foot` |
| brightnessctl | `brightnessctl` | `brightnessctl` | `brightnessctl` | `brightnessctl` | `brightnessctl` | `app-misc/brightnessctl` (GURU) | `brightnessctl` |
| ddcutil | `ddcutil` | `ddcutil` | `ddcutil` | `ddcutil` | `ddcutil` | `app-misc/ddcutil` | `ddcutil` |
| gammastep | `gammastep` | `gammastep` | `gammastep` | `gammastep` | `gammastep` | `x11-misc/gammastep` | `gammastep` (testing) |
| NetworkManager | `network-manager` | `NetworkManager` | `NetworkManager` | `networkmanager` | `NetworkManager` | `net-misc/networkmanager` | `networkmanager` |
| polkit | `polkitd` | `polkit` | `polkit` | `polkit` | `polkit` | `sys-auth/polkit` | `polkit` |
| pipewire-pulse | `pipewire-pulse` | `pipewire-pulseaudio` | `pipewire-pulseaudio` | `pipewire-pulse` | `pipewire` | `media-video/pipewire` | `pipewire-pulse` |
| qt6ct | `qt6ct` | `qt6ct` | `qt6ct` | `qt6ct` | `qt6ct` | `gui-apps/qt6ct` | `qt6ct` (testing) |
| slurp, grim, wf-recorder | same names | same names | same names | same names | same names | `gui-apps/` and the name | same names |
| ffmpeg | `ffmpeg` | `ffmpeg-free` | `ffmpeg` | `ffmpeg` | `ffmpeg` | `media-video/ffmpeg` | `ffmpeg` |
| tesseract | `tesseract-ocr` | `tesseract` | `tesseract-ocr` | `tesseract` | `tesseract-ocr` | `app-text/tesseract` | `tesseract-ocr` |
| zbar | `zbar-tools` | `zbar` | `zbar` | `zbar` | `zbar` | `media-gfx/zbar` | `zbar` |
| udisks2 | `udisks2` | `udisks2` | `udisks2` | `udisks2` | `udisks2` | `sys-fs/udisks` | `udisks2` |
| KDE Connect | `kdeconnect` | `kde-connect` | `kdeconnect-kde` | `kdeconnect` | `kdeconnect` | `kde-misc/kdeconnect` | `kdeconnect` |
| wvkbd | `wvkbd` | not sure | `wvkbd` (not Leap) | AUR | `wvkbd` | - | `wvkbd` |
| greetd | `greetd` | `greetd` | `greetd` | `greetd` | `greetd` | `gui-libs/greetd` | `greetd` |

The two portals, Nautilus, gnome-keyring, gnome-control-center, curl, BlueZ
(`bluez`), UPower (`upower`) and `power-profiles-daemon` have the same name
everywhere. Gentoo adds its category.

On NixOS the module in `packaging/nix` brings the required ones and most of the
optional ones.

**How sure are these names?** Debian and Ubuntu names were looked up in Ubuntu's
package lists. Void, Gentoo and Alpine names were looked up in their package
trees. All on 30 December 2026. Fedora, openSUSE and Arch names were only partly
looked up, and no install was tried there, so tell us if one is wrong.

**openSUSE and Quickshell.** We couldn't find an official `quickshell` package.
`install.sh` uses the repository that Quickshell's install page names. You can
also build it with `packaging/niri/rpm/quickshell.spec`.

## To build it

| What | Why |
|---|---|
| Rust 1.91 or newer, with cargo | `waxwingd` and `waxwing` are written in Rust. One of the libraries, notify-types, needs 1.91. |
| A C compiler | Rust uses it to put the program together. |
| make | Runs the build and puts files in place. |

The Rust libraries are listed with exact versions in `Cargo.lock`. The big ones:

| Library | Why |
|---|---|
| serde_json, toml_edit | Reading and writing messages and the settings file without losing your comments |
| image | Opening wallpapers to find their colours |
| chrono, chrono-tz, rrule | Dates, time zones and repeating events |
| notify | Noticing when you edit the settings file |
| libloading | Opening the NVIDIA library only if it's there |
| zbus | Talking to D-Bus: locking before sleep, your phone, the charge limit |
| qrcode | Drawing QR codes for Wi-Fi |
| libc | Giving memory back after opening big pictures |
| signal-hook | Closing properly when asked to stop |
| base64 | Turning pictures and other data into text for JSON |
| clap, clap_complete | The `waxwing` command and its tab completion |
