# xwayland-satellite for openSUSE Leap.
# Get the source files with: packaging/niri/get-sources.sh

# cargo makes no debug files in the way rpm wants them.
%global debug_package %{nil}

Name:           xwayland-satellite
Version:        0.8.3
Release:        0
Summary:        Runs X11 apps in Wayland desktops that have no X11 support
License:        MPL-2.0
URL:            https://github.com/Supreeeme/xwayland-satellite
Source0:        %{url}/archive/refs/tags/v%{version}.tar.gz#/%{name}-%{version}.tar.gz
Source1:        %{name}-%{version}-vendor.tar.xz
BuildRequires:  cargo >= 1.85
BuildRequires:  rust >= 1.85
BuildRequires:  clang-devel
BuildRequires:  pkgconfig
BuildRequires:  pkgconfig(xcb)
BuildRequires:  pkgconfig(xcb-cursor)
Requires:       xwayland >= 23.1

%description
niri starts this by itself when an X11 app opens. Without it, apps like Steam
and Discord don't work in niri.

%prep
%autosetup -a 1
mkdir -p .cargo
cat > .cargo/config.toml <<END
[source.crates-io]
replace-with = "vendored-sources"

[source.vendored-sources]
directory = "$PWD/vendor"
END

%build
# The build asks git for a version and there is no git here.
export VERGEN_GIT_DESCRIBE=v%{version}
cargo build --release --frozen

%install
install -Dm755 target/release/xwayland-satellite %{buildroot}%{_bindir}/xwayland-satellite
install -Dm644 xwayland-satellite.man %{buildroot}%{_mandir}/man1/xwayland-satellite.1

%files
%license LICENSE
%doc README.md
%{_bindir}/xwayland-satellite
%{_mandir}/man1/xwayland-satellite.1*

%changelog
