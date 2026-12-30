#!/bin/sh
# Downloads niri and xwayland-satellite and turns them into Debian source
# packages (and the tar files the .spec files need). Results go in dist/niri/.
set -eu
export XZ_OPT="-T0"

niri=26.12
satellite=0.8.3

here=$(cd "$(dirname "$0")" && pwd)
out="${DIST:-$here/../../dist}/niri"
mkdir -p "$out"
out=$(cd "$out" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"

get() {
    echo "Downloading $1"
    curl --fail --silent --show-error --location --output "$2" "$1"
}

get "https://github.com/niri-wm/niri/archive/refs/tags/v$niri.tar.gz" "$out/niri-$niri.tar.gz"
get "https://github.com/niri-wm/niri/releases/download/v$niri/niri-$niri-vendored-dependencies.tar.xz" \
    "$out/niri-$niri-vendored-dependencies.tar.xz"
get "https://github.com/Supreeeme/xwayland-satellite/archive/refs/tags/v$satellite.tar.gz" \
    "$out/xwayland-satellite-$satellite.tar.gz"

# xwayland-satellite doesn't publish its libraries, so collect them here.
tar -xzf "$out/xwayland-satellite-$satellite.tar.gz"
(cd "xwayland-satellite-$satellite" && cargo vendor --locked vendor > /dev/null)
tar -cJf "$out/xwayland-satellite-$satellite-vendor.tar.xz" --owner=0 --group=0 \
    -C "xwayland-satellite-$satellite" vendor

# debian_source NAME VERSION VENDOR_FILE
debian_source() {
    cp "$out/$1-$2.tar.gz" "$1_$2.orig.tar.gz"
    cp "$3" "$1_$2.orig-vendor.tar.xz"
    rm -rf "$1-$2"
    tar -xzf "$1_$2.orig.tar.gz"
    tar -xJf "$1_$2.orig-vendor.tar.xz" -C "$1-$2"
    cp -r "$here/$1/debian" "$1-$2/debian"
    dpkg-source -b "$1-$2"
    cp "$1_$2"* "$out/"
}

if command -v dpkg-source > /dev/null; then
    debian_source niri "$niri" "$out/niri-$niri-vendored-dependencies.tar.xz"
    debian_source xwayland-satellite "$satellite" "$out/xwayland-satellite-$satellite-vendor.tar.xz"
else
    echo "No dpkg-source here, so only the tar files were made."
fi
echo "Everything is in $out"
