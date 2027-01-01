#!/bin/sh
# Installs Waxwing from this folder.
#
#   ./install.sh             shows every command, asks once, then runs them
#   ./install.sh --dry-run   only shows the commands
#   ./install.sh --yes       doesn't ask
#
# There is no package repository for Waxwing yet, so this builds it from source
# and puts it in /usr/local. ./uninstall.sh takes it out again.
# If you want a real package instead, read docs/packaging.md.

set -eu
cd "$(dirname "$0")"

dry_run=no
ask=yes
for option in "$@"; do
    case "$option" in
        --dry-run) dry_run=yes ;;
        --yes) ask=no ;;
        -h | --help)
            sed -n '2,11s/^# \{0,1\}//p' "$0"
            exit 0
            ;;
        *)
            echo "I don't know the option $option. Try --help."
            exit 1
            ;;
    esac
done

stop() {
    printf '%s\n' "$@" >&2
    exit 1
}

# ---------------------------------------------------------------- which distro

# Tests can point this at another file.
os_release="${OS_RELEASE:-/etc/os-release}"
[ -r "$os_release" ] || stop "Couldn't read $os_release, so I don't know which Linux this is."

# Reads one value from the file, without the quotes.
os() {
    sed -n "s/^$1=//p" "$os_release" | tr -d "\"'" | head -n 1
}

name=$(os PRETTY_NAME)
distro=""
# ID_LIKE says what a smaller distro is based on. Try the real name first.
for id in $(os ID) $(os ID_LIKE); do
    case "$id" in
        debian | ubuntu) distro=debian ;;
        fedora) distro=fedora ;;
        opensuse* | suse) distro=suse ;;
        arch) distro=arch ;;
        void) distro=void ;;
        alpine) distro=alpine ;;
        gentoo) distro=gentoo ;;
        nixos) distro=nixos ;;
    esac
    [ -z "$distro" ] || break
done

# These can't be changed by copying files into them.
if [ -e /run/ostree-booted ]; then
    stop "$name keeps its system files read-only." "Follow the part about atomic systems in docs/install.md."
fi
case "$(os ID)" in
    opensuse-microos | opensuse-aeon | opensuse-kalpa)
        stop "$name keeps its system files read-only." "Follow the part about atomic systems in docs/install.md."
        ;;
esac
case "$distro" in
    "") stop "I don't know ${name:-this Linux}. docs/other-distros.md explains how to install by hand." ;;
    nixos) stop "On NixOS use the flake in packaging/nix. docs/install.md shows how." ;;
    gentoo) stop "On Gentoo use the ebuild in packaging/gentoo. docs/install.md shows how." ;;
esac

if [ "$(id -u)" = 0 ] && [ "$dry_run" = no ]; then
    stop "Run this as your normal user. It asks for your password when it needs to."
fi

# ---------------------------------------------------------- what has to be run

# Alpine and Void people sometimes have doas instead of sudo.
root=sudo
if ! command -v sudo > /dev/null && command -v doas > /dev/null; then
    root=doas
fi

plan=""
extra_repo=no
add() {
    plan="$plan$*
"
}

have() {
    command -v "$1" > /dev/null 2>&1
}

# new_enough VERSION MINIMUM
new_enough() {
    [ "$(printf '%s\n%s\n' "$2" "$1" | sort -V | head -n 1)" = "$2" ]
}

rust_needed=1.91

case "$distro" in
    debian)
        pam=debian
        packages="cargo rustc gcc make wireplumber wl-clipboard xdg-utils
            libglib2.0-bin qml6-module-qtquick-effects qml6-module-qtquick-layouts
            qml6-module-qtquick-shapes qml6-module-qtquick-templates
            qml6-module-qtquick-window qt6-svg-plugins qt6-image-formats-plugins
            brightnessctl curl gammastep foot grim slurp wf-recorder
            udisks2 nautilus gnome-keyring
            xdg-desktop-portal-gnome xdg-desktop-portal-gtk"
        backports=""
        if [ "$(os VERSION_CODENAME)" = trixie ]; then
            # Debian 13 itself has an older Rust and no Quickshell.
            backports="-t trixie-backports"
        fi
        add "$root apt update"
        # shellcheck disable=SC2086
        add "$root apt install" $backports $packages quickshell
        ;;
    fedora)
        pam=fedora
        packages="cargo rust gcc make niri xwayland-satellite wireplumber
            wl-clipboard xdg-utils glib2 dbus-tools qt6-qtdeclarative qt6-qtsvg
            qt6-qtimageformats brightnessctl curl gammastep foot grim slurp wf-recorder
            udisks2 nautilus
            gnome-keyring xdg-desktop-portal-gnome xdg-desktop-portal-gtk"
        # Fedora's own Quickshell is 0.2.1 and we need 0.3.
        add "$root dnf copr enable errornointernet/quickshell"
        # shellcheck disable=SC2086
        add "$root dnf install" $packages quickshell
        ;;
    suse)
        pam=suse
        packages="cargo rust gcc make niri xwayland-satellite wireplumber
            wl-clipboard xdg-utils glib2-tools qt6-declarative-imports libQt6Svg6
            qt6-imageformats brightnessctl curl gammastep foot grim slurp wf-recorder
            udisks2 nautilus
            gnome-keyring xdg-desktop-portal-gnome xdg-desktop-portal-gtk"
        # openSUSE has no Quickshell of its own that we could find. This is the
        # repository that Quickshell's install page names. The 110 means that
        # openSUSE's own packages still go first.
        if [ "$(os ID)" = opensuse-tumbleweed ] && ! zypper -q search -x quickshell > /dev/null 2>&1; then
            add "$root zypper addrepo -f -p 110 https://download.opensuse.org/repositories/home:/AvengeMedia:/danklinux/openSUSE_Tumbleweed/ danklinux"
            extra_repo=yes
        fi
        # shellcheck disable=SC2086
        add "$root zypper install" $packages quickshell
        ;;
    arch)
        pam=arch
        packages="rust gcc make niri quickshell xwayland-satellite wireplumber
            wl-clipboard xdg-utils glib2 qt6-declarative qt6-svg qt6-imageformats
            brightnessctl curl gammastep foot grim slurp wf-recorder
            udisks2 nautilus gnome-keyring
            xdg-desktop-portal-gnome xdg-desktop-portal-gtk"
        # Arch wants the whole system updated together with new packages.
        # shellcheck disable=SC2086
        add "$root pacman -Syu --needed" $packages
        ;;
    void)
        pam=void
        packages="cargo rust gcc make niri quickshell xwayland-satellite
            wireplumber wl-clipboard xdg-utils glib qt6-declarative qt6-svg
            qt6-imageformats brightnessctl curl gammastep foot grim slurp wf-recorder
            udisks2 nautilus
            gnome-keyring xdg-desktop-portal-gnome xdg-desktop-portal-gtk"
        # shellcheck disable=SC2086
        add "$root xbps-install -Su" $packages
        ;;
    alpine)
        pam=alpine
        packages="cargo rust gcc musl-dev make niri wireplumber wl-clipboard
            xdg-utils glib dbus qt6-qtdeclarative qt6-qtsvg qt6-qtimageformats
            brightnessctl curl foot grim slurp wf-recorder
            udisks2 nautilus gnome-keyring
            xdg-desktop-portal-gnome xdg-desktop-portal-gtk"
        # Alpine has no Quickshell, and gammastep is only in its testing repository.
        # shellcheck disable=SC2086
        add "$root apk add" $packages
        ;;
esac

systemd=no
if [ -d /run/systemd/system ]; then
    systemd=yes
fi

# "make" runs as you. Only putting the files in place needs root.
add "make build CARGO_TARGET_DIR=target"
# The login entry goes in /usr/share because some login screens only look there.
add "$root make install PREFIX=/usr/local SESSIONDIR=/usr/share/wayland-sessions" \
    "PAM=$pam SYSTEMD=$systemd ENABLE_UNITS=yes CARGO_TARGET_DIR=target"
add "$root fc-cache"

# -------------------------------------------------------------- show it and ask

echo "This is $name. To install Waxwing I would run:"
echo
printf '%s' "$plan" | while IFS= read -r line; do
    # Long package lists read better on more than one line.
    printf '  %s\n' "$line" | fold -s -w 76 | sed '2,$s/^/      /'
done
echo
echo "Files go in /usr/local, except the login entry (/usr/share/wayland-sessions)"
echo "and the lock screen's password file (/etc/pam.d/waxwing)."
if [ "$distro" = fedora ]; then
    echo "The COPR is the one that Quickshell's install page names. It isn't run by"
    echo "Fedora or by us."
fi

if [ "$extra_repo" = yes ]; then
    echo "The danklinux repository is the one that Quickshell's install page names. It"
    echo "isn't run by openSUSE or by us."
fi

if [ "$dry_run" = yes ]; then
    echo
    echo "This was a dry run, so nothing was changed."
    exit 0
fi

if [ "$(os VERSION_CODENAME)" = trixie ] && ! apt-cache policy | grep -q trixie-backports; then
    stop "" "Turn on trixie-backports first. docs/install.md has the commands."
fi

# niri isn't in Debian, Ubuntu or Leap, so it has to be there already.
if [ "$distro" = debian ] && ! have niri; then
    stop "" "$name has no niri package, so make one first:" \
        "  packaging/niri/build-debs.sh" \
        "That takes about half an hour. Then run this again."
elif [ "$(os ID)" = opensuse-leap ] && ! have niri; then
    stop "" "$name has no niri package. docs/install.md says what to do."
fi

if [ "$ask" = yes ]; then
    echo
    printf 'Run these now? [y/N] '
    read -r answer
    case "$answer" in
        y | Y | yes) ;;
        *) stop "Nothing was changed." ;;
    esac
fi

# Read the plan through number 3, so the commands can still use the keyboard.
while IFS= read -r line <&3; do
    echo
    echo "+ $line"
    case "$line" in
        make*)
            # Check now, because the step before might have installed Rust.
            version=$(rustc --version 2> /dev/null | cut -d ' ' -f 2)
            if ! new_enough "${version:-0}" "$rust_needed"; then
                stop "Waxwing needs Rust $rust_needed or newer and this is ${version:-missing}." \
                    "You can get a newer one from https://rustup.rs, then run this again."
            fi
            ;;
    esac
    sh -c "$line" || stop "" "That command failed, so I stopped here."
done 3<<END
$(printf '%s' "$plan")
END

echo
version=$(quickshell --version 2> /dev/null | sed -n 's/^[Qq]uickshell \([0-9.]*\).*/\1/p' | head -n 1)
if ! new_enough "${version:-0}" 0.3; then
    echo "Watch out: Quickshell is ${version:-missing}, but Waxwing needs 0.3 or newer."
fi
echo "Done. Log out and pick Waxwing on the login screen."
echo "If something is wrong, run: waxwing doctor"
