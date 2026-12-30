#!/bin/sh
# Packs the source for package builds. Everything ends up in dist/.
#
#   packaging/make-source.sh         the source and the Rust libraries
#   packaging/make-source.sh --deb   also a Debian source package
#
# Build servers have no internet, so the Rust libraries go in their own file.
# This script does need internet, unless cargo already has them saved.
set -eu
export XZ_OPT="-T0"   # use every CPU core

cd "$(dirname "$0")/.."
version=$(sed -n 's/^version = "\(.*\)"/\1/p' Cargo.toml | head -n 1)
name="waxwing-$version"
dist="${DIST:-$PWD/dist}"   # set DIST to put the files somewhere else

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$dist" "$work/$name"

# debian/ has to be at the top of a Debian source package, so it isn't here.
tar -c --exclude=./dist --exclude=./target --exclude=./.git --exclude=./vendor . |
    tar -x -C "$work/$name"
tar -czf "$dist/$name.tar.gz" --owner=0 --group=0 -C "$work" "$name"

# cargo prints the settings that make it use the vendor folder.
(
    cd "$work/$name"
    mkdir -p .cargo
    cargo vendor --locked vendor > .cargo/config.toml
)
tar -cJf "$dist/$name-vendor.tar.xz" --owner=0 --group=0 -C "$work/$name" vendor .cargo
cp packaging/rpm/waxwing.spec "$dist/"
echo "Made $name.tar.gz, $name-vendor.tar.xz and waxwing.spec in $dist"

if [ "${1:-}" = "--deb" ]; then
    cp "$dist/$name.tar.gz" "$work/waxwing_$version.orig.tar.gz"
    # Debian unpacks this second file into a folder called vendor.
    tar -cJf "$work/waxwing_$version.orig-vendor.tar.xz" --owner=0 --group=0 \
        -C "$work/$name" vendor
    rm -rf "$work/$name/.cargo"
    cp -r "$work/$name/packaging/debian" "$work/$name/debian"
    (cd "$work" && dpkg-source -b "$name")
    cp "$work"/waxwing_"$version"* "$dist/"
    echo "Made waxwing_$version-1.dsc in $dist"
fi
