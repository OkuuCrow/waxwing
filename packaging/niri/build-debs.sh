#!/bin/sh
# Builds niri and xwayland-satellite as .deb packages and offers to install
# them. For Debian and Ubuntu, which don't have niri.
set -eu
cd "$(dirname "$0")"

# "apt build-dep" reads what a package needs to build from its .dsc file.
# Debian 13 needs Rust from backports.
backports=""
if grep -q '^VERSION_CODENAME=trixie' /etc/os-release; then
    backports="-t trixie-backports"
fi

echo "This installs build tools with apt and builds two packages in dist/niri/."
echo "It asks for your password. Building takes about half an hour."
printf 'Continue? [y/N] '
read -r answer
case "$answer" in
    y | Y | yes) ;;
    *) exit 1 ;;
esac

set -x   # show each command
# shellcheck disable=SC2086
sudo apt install $backports cargo rustc curl dpkg-dev debhelper xz-utils
./get-sources.sh
cd ../../dist/niri
for name in xwayland-satellite niri; do
    # shellcheck disable=SC2086
    sudo apt build-dep $backports "./$(ls "$name"_*.dsc)"
    rm -rf "build-$name"
    dpkg-source -x "$name"_*.dsc "build-$name"
    (cd "build-$name" && dpkg-buildpackage -b -us -uc)
done
sudo apt install ./niri_*.deb ./xwayland-satellite_*.deb
