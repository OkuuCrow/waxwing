# Quickshell, for openSUSE releases and Fedora versions whose own package is
# missing or older than 0.3. Check for an official package first.
#
# Quickshell uses private parts of Qt, so it only works with the exact Qt it was
# built with. The build service rebuilds it when Qt changes. If you build it
# yourself, you have to do that by hand after each Qt update.

%global debug_package %{nil}

Name:           quickshell
Version:        0.3.2
Release:        0
Summary:        Toolkit for making desktop shells with QML
License:        LGPL-3.0-only
URL:            https://github.com/quickshell-mirror/quickshell
Source0:        %{url}/archive/refs/tags/v%{version}.tar.gz#/%{name}-%{version}.tar.gz
BuildRequires:  cmake
BuildRequires:  gcc-c++
BuildRequires:  pkgconfig
BuildRequires:  spirv-tools
BuildRequires:  vulkan-headers
BuildRequires:  cmake(CLI11)
BuildRequires:  cmake(Qt6CorePrivate)
BuildRequires:  cmake(Qt6QuickPrivate)
BuildRequires:  cmake(Qt6ShaderTools)
BuildRequires:  cmake(Qt6WaylandClient)
BuildRequires:  cmake(Qt6WaylandClientPrivate)
BuildRequires:  cmake(Qt6Widgets)
BuildRequires:  pkgconfig(gbm)
BuildRequires:  pkgconfig(glib-2.0)
BuildRequires:  pkgconfig(jemalloc)
BuildRequires:  pkgconfig(libdrm)
BuildRequires:  pkgconfig(libpipewire-0.3)
BuildRequires:  pkgconfig(pam)
BuildRequires:  pkgconfig(polkit-agent-1)
BuildRequires:  pkgconfig(wayland-client)
BuildRequires:  pkgconfig(wayland-protocols)
BuildRequires:  pkgconfig(xcb)
%if 0%{?suse_version}
BuildRequires:  ninja
Requires:       libQt6Svg6
%requires_eq    libQt6Core6
%else
BuildRequires:  ninja-build
Requires:       qt6-qtsvg
%{?_qt6:Requires: %{_qt6}%{?_isa} = %{_qt6_version}}
%endif

%description
Quickshell runs desktop shells (bars, panels, lock screens) that are written in
QML. The Waxwing desktop uses it.

%prep
%autosetup -p1

%build
# The crash handler needs cpptrace, which most distros don't have.
cmake -GNinja -B build \
    -DCMAKE_BUILD_TYPE=RelWithDebInfo \
    -DCMAKE_INSTALL_PREFIX=%{_prefix} \
    -DCMAKE_CXX_FLAGS="%{optflags}" \
    -DDISTRIBUTOR="Waxwing packages (github.com/OkuuCrow/waxwing)" \
    -DINSTALL_QML_PREFIX=%{_lib}/qt6/qml \
    -DCRASH_HANDLER=OFF
cmake --build build %{?_smp_mflags}

%install
DESTDIR=%{buildroot} cmake --install build

%files
%license LICENSE
%doc README.md
%{_bindir}/quickshell
%{_bindir}/qs
%{_libdir}/qt6/qml/Quickshell
%{_datadir}/applications/org.quickshell.desktop
%{_datadir}/icons/hicolor/scalable/apps/org.quickshell.svg

%changelog
