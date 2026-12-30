# niri for openSUSE Leap, which has no niri package. Tumbleweed and Fedora have
# their own, so use those there.
# Get the source files with: packaging/niri/get-sources.sh

# niri wants readable crash reports, so leave the names of functions in.
%global debug_package %{nil}
%global __strip /bin/true

Name:           niri
Version:        26.12
Release:        0
Summary:        Scrollable-tiling Wayland compositor
License:        GPL-3.0-or-later
URL:            https://github.com/niri-wm/niri
Source0:        %{url}/archive/refs/tags/v%{version}.tar.gz#/%{name}-%{version}.tar.gz
Source1:        %{url}/releases/download/v%{version}/%{name}-%{version}-vendored-dependencies.tar.xz
# The same file the Debian package uses.
Source2:        cargo-config.toml
BuildRequires:  cargo >= 1.88
BuildRequires:  rust >= 1.88
BuildRequires:  clang-devel
BuildRequires:  pkgconfig
BuildRequires:  systemd-rpm-macros
BuildRequires:  pkgconfig(cairo-gobject)
BuildRequires:  pkgconfig(dbus-1)
BuildRequires:  pkgconfig(egl)
BuildRequires:  pkgconfig(gbm)
BuildRequires:  pkgconfig(libdisplay-info)
BuildRequires:  pkgconfig(libinput)
BuildRequires:  pkgconfig(libpipewire-0.3)
BuildRequires:  pkgconfig(libseat)
BuildRequires:  pkgconfig(libudev)
BuildRequires:  pkgconfig(pangocairo)
BuildRequires:  pkgconfig(systemd)
BuildRequires:  pkgconfig(wayland-server)
BuildRequires:  pkgconfig(xkbcommon)
# niri opens these while running, so rpm can't find them by itself.
Requires:       libwayland-server0
Requires:       Mesa-dri
Requires:       Mesa-libEGL1
Recommends:     gnome-keyring
Recommends:     xdg-desktop-portal-gnome
Recommends:     xdg-desktop-portal-gtk
Recommends:     xwayland-satellite >= 0.7

%description
Windows are placed in columns on a strip that goes on to the right. Opening a
new window never resizes the ones you already have.

%prep
%autosetup -a 1
mkdir -p .cargo
sed "s#@VENDOR@#$PWD/vendor#" %{SOURCE2} > .cargo/config.toml

%build
export NIRI_BUILD_COMMIT=916ab0a
cargo build --release --frozen
target/release/niri completions bash > niri.bash
target/release/niri completions zsh > _niri
target/release/niri completions fish > niri.fish

%install
install -Dm755 target/release/niri %{buildroot}%{_bindir}/niri
install -Dm755 resources/niri-session %{buildroot}%{_bindir}/niri-session
install -Dm644 resources/niri.desktop %{buildroot}%{_datadir}/wayland-sessions/niri.desktop
install -Dm644 resources/niri-portals.conf %{buildroot}%{_datadir}/xdg-desktop-portal/niri-portals.conf
install -Dm644 resources/niri.service %{buildroot}%{_userunitdir}/niri.service
install -Dm644 resources/niri-shutdown.target %{buildroot}%{_userunitdir}/niri-shutdown.target
install -Dm644 resources/rs.bxt.niri.desktop %{buildroot}%{_datadir}/applications/rs.bxt.niri.desktop
install -Dm644 resources/niri.png %{buildroot}%{_datadir}/icons/hicolor/256x256/apps/niri.png
install -Dm644 resources/niri.svg %{buildroot}%{_datadir}/icons/hicolor/scalable/apps/niri.svg
install -Dm644 niri.bash %{buildroot}%{_datadir}/bash-completion/completions/niri
install -Dm644 _niri %{buildroot}%{_datadir}/zsh/site-functions/_niri
install -Dm644 niri.fish %{buildroot}%{_datadir}/fish/vendor_completions.d/niri.fish

%files
%license LICENSE
%doc README.md
%{_bindir}/niri
%{_bindir}/niri-session
%dir %{_datadir}/wayland-sessions
%{_datadir}/wayland-sessions/niri.desktop
%dir %{_datadir}/xdg-desktop-portal
%{_datadir}/xdg-desktop-portal/niri-portals.conf
%{_userunitdir}/niri.service
%{_userunitdir}/niri-shutdown.target
%{_datadir}/applications/rs.bxt.niri.desktop
%{_datadir}/icons/hicolor/*/apps/niri.*
%{_datadir}/bash-completion/completions/niri
%dir %{_datadir}/zsh
%dir %{_datadir}/zsh/site-functions
%{_datadir}/zsh/site-functions/_niri
%dir %{_datadir}/fish
%dir %{_datadir}/fish/vendor_completions.d
%{_datadir}/fish/vendor_completions.d/niri.fish

%changelog
