# Works on Fedora and openSUSE. Make the two source files first with:
#   packaging/make-source.sh

%if 0%{?suse_version}
%global pam_family suse
%else
%global pam_family fedora
%endif

# The Makefile already strips the programs, so there's nothing left to put in
# a debug package.
%global debug_package %{nil}

Name:           waxwing
Version:        0.6.0
Release:        1%{?dist}
Summary:        Desktop environment built on the niri window manager
# The programs are GPL-3.0-or-later. The logo is CC-BY-SA-4.0 and the fonts
# are OFL-1.1. The rest are the Rust libraries inside the programs.
License:        GPL-3.0-or-later AND CC-BY-SA-4.0 AND OFL-1.1 AND MIT AND Apache-2.0 AND ISC AND BSD-3-Clause AND Unicode-3.0 AND Zlib
URL:            https://github.com/OkuuCrow/waxwing
Source0:        %{url}/releases/download/v%{version}/%{name}-%{version}.tar.gz
Source1:        %{url}/releases/download/v%{version}/%{name}-%{version}-vendor.tar.xz

BuildRequires:  cargo >= 1.91
BuildRequires:  rust >= 1.91
BuildRequires:  desktop-file-utils
BuildRequires:  gcc
BuildRequires:  make
BuildRequires:  systemd-rpm-macros

Requires:       niri >= 26.04
Requires:       quickshell >= 0.3.0
Requires:       hicolor-icon-theme
Requires:       wireplumber
Requires:       wl-clipboard
Requires:       xdg-utils
Recommends:     %{name}-wallpapers = %{version}-%{release}
Recommends:     xwayland-satellite >= 0.7
Recommends:     xdg-desktop-portal-gnome
Recommends:     xdg-desktop-portal-gtk
Recommends:     brightnessctl
Recommends:     curl
Recommends:     foot
Recommends:     gammastep
Recommends:     gnome-keyring
Recommends:     nautilus
Recommends:     NetworkManager
Recommends:     bluez
Recommends:     upower
Recommends:     grim
Recommends:     slurp
Recommends:     udisks2
Recommends:     wf-recorder
Suggests:       cava
Suggests:       ddcutil
Suggests:       ffmpeg-free
Suggests:       greetd
Suggests:       swaybg
Suggests:       tesseract
Suggests:       unzip
Suggests:       zbar
Suggests:       gnome-control-center
Suggests:       qt6ct
Suggests:       %{name}-doc

# These have different names on each distro.
%if 0%{?suse_version}
Requires:       dbus-1
Requires:       glib2-tools
Requires:       qt6-declarative-imports
Requires:       libQt6Svg6
Recommends:     qt6-imageformats
Recommends:     pipewire-pulseaudio
Recommends:     polkit
Recommends:     power-profiles-daemon
%else
Requires:       dbus-tools
Requires:       glib2
Requires:       qt6-qtdeclarative
Requires:       qt6-qtsvg
Recommends:     qt6-qtimageformats
Recommends:     pipewire-pulseaudio
Recommends:     polkit
Recommends:     (tuned-ppd or power-profiles-daemon)
%endif

%description
Waxwing adds a bar, app launcher, notifications, lock screen, calendar and
settings to niri, a window manager that puts windows side by side on a strip
you can scroll. The colours of the desktop follow the wallpaper.

It has its own entry on the login screen. An existing niri setup is left alone.

%package wallpapers
Summary:        Photos used as wallpapers by the Waxwing desktop
License:        CC-BY-SA-4.0
BuildArch:      noarch
Supplements:    %{name}

%description wallpapers
Six photos under the CC BY-SA 4.0 licence. The names of the photographers are
in credits.json and shown in the wallpaper picker.

%package doc
Summary:        Documentation for the Waxwing desktop
License:        GPL-3.0-or-later
BuildArch:      noarch

%description doc
Install guide, list of settings, and how the parts of Waxwing talk to each
other, as plain Markdown files.

%prep
# -a 1 also unpacks the Rust libraries, so no internet is needed.
%autosetup -a 1

%build
%make_build build

%install
%make_install PREFIX=%{_prefix} PAM=%{pam_family} \
    UNITDIR=%{_userunitdir} PRESETDIR=%{_userpresetdir} \
    DOCDIR=%{_docdir}/%{name}

%check
desktop-file-validate %{buildroot}%{_datadir}/applications/waxwing-settings.desktop
desktop-file-validate %{buildroot}%{_datadir}/applications/waxwing-annotate.desktop
cargo test --release --locked

%post
%systemd_user_post waxwing.target

%preun
%systemd_user_preun waxwing.target waxwing-shell.service waxwingd.service

%postun
%systemd_user_postun waxwing.target

%files
%license LICENSE assets/fonts/OFL.txt
%config(noreplace) %{_sysconfdir}/pam.d/waxwing
%{_bindir}/waxwing
%{_bindir}/waxwingd
%{_bindir}/waxwing-session
%{_bindir}/waxwing-greeter
%{_userunitdir}/waxwing.target
%{_userunitdir}/waxwingd.service
%{_userunitdir}/waxwing-shell.service
%{_userunitdir}/waxwing-cleanup.service
%{_userpresetdir}/80-waxwing.preset
%dir %{_datadir}/waxwing
%dir %{_datadir}/waxwing/data
%{_datadir}/icons/Waxwing
%{_datadir}/icons/Waxwing-Light
%{_datadir}/waxwing/assets
%{_datadir}/waxwing/nvidia
%{_datadir}/waxwing/greeter
%{_datadir}/waxwing/shell
%{_datadir}/waxwing/data/effects
%{_datadir}/waxwing/data/templates
%{_datadir}/waxwing/data/*.*
%{_datadir}/applications/waxwing-settings.desktop
%{_datadir}/applications/waxwing-annotate.desktop
%{_datadir}/fonts/waxwing
%{_datadir}/icons/hicolor/scalable/apps/waxwing.svg
%{_datadir}/icons/hicolor/symbolic/apps/waxwing-symbolic.svg
# These folders usually belong to the login screen or the shells, which might
# not be installed.
%dir %{_datadir}/wayland-sessions
%{_datadir}/wayland-sessions/waxwing.desktop
%{_datadir}/bash-completion/completions/waxwing
%dir %{_datadir}/zsh
%dir %{_datadir}/zsh/site-functions
%{_datadir}/zsh/site-functions/_waxwing
%dir %{_datadir}/fish
%dir %{_datadir}/fish/vendor_completions.d
%{_datadir}/fish/vendor_completions.d/waxwing.fish

%files wallpapers
%dir %{_datadir}/waxwing
%dir %{_datadir}/waxwing/data
%{_datadir}/waxwing/data/wallpapers

%files doc
%{_docdir}/%{name}

%changelog
* Thu Dec 31 2026 Jacob Holby <OkuuCrow@users.noreply.github.com> - 0.6.0-1
- App icons from the KDE Store, and icon themes that show right away

* Thu Dec 31 2026 Jacob Holby <OkuuCrow@users.noreply.github.com> - 0.5.0-1
- Our own mouse cursors, cursors from the KDE Store, and switches for wax and flames

* Thu Dec 31 2026 Jacob Holby <OkuuCrow@users.noreply.github.com> - 0.4.0-1
- New logo, a 3D bird, to-do list, forecast, focus candles, automations, backups

* Thu Dec 31 2026 Jacob Holby <OkuuCrow@users.noreply.github.com> - 0.3.0-1
- A new look, many animations, our own wallpaper and more settings

* Wed Dec 30 2026 Jacob Holby <OkuuCrow@users.noreply.github.com> - 0.2.0-1
- Login screen, recording, drawing on screenshots, desktop widgets and more

* Wed Dec 30 2026 Jacob Holby <OkuuCrow@users.noreply.github.com> - 0.1.0-1
- First release
