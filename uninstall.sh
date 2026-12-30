#!/bin/sh
# Takes out a Waxwing that was installed with ./install.sh.
#
#   ./uninstall.sh             removes the program and keeps your settings
#   ./uninstall.sh --purge     also deletes your settings, calendar and history
#   ./uninstall.sh --dry-run   only shows what it would do
#
# Things like niri and Quickshell stay, because you might use them without
# Waxwing.

set -eu
cd "$(dirname "$0")"

purge=no
dry_run=no
for option in "$@"; do
    case "$option" in
        --purge) purge=yes ;;
        --dry-run) dry_run=yes ;;
        -h | --help)
            sed -n '2,9s/^# \{0,1\}//p' "$0"
            exit 0
            ;;
        *)
            echo "I don't know the option $option. Try --help."
            exit 1
            ;;
    esac
done

if [ "$(id -u)" = 0 ] && [ "$dry_run" = no ]; then
    echo "Run this as your normal user. It asks for your password when it needs to."
    exit 1
fi

# If a package put Waxwing here, the package manager should remove it.
if [ -e /usr/bin/waxwingd ]; then
    echo "Waxwing was installed as a package. Remove it with one of these:"
    echo "  sudo apt remove waxwing"
    echo "  sudo dnf remove waxwing"
    echo "  sudo zypper remove waxwing"
    echo "  sudo pacman -R waxwing"
    exit 1
fi

root=sudo
if ! command -v sudo > /dev/null && command -v doas > /dev/null; then
    root=doas
fi

remove="make uninstall PREFIX=/usr/local SESSIONDIR=/usr/share/wayland-sessions"
folders="
${XDG_CONFIG_HOME:-$HOME/.config}/waxwing
${XDG_DATA_HOME:-$HOME/.local/share}/waxwing
${XDG_STATE_HOME:-$HOME/.local/state}/waxwing
${XDG_CACHE_HOME:-$HOME/.cache}/waxwing
"

echo "This runs:"
echo "  $root $remove"
if [ "$purge" = yes ]; then
    echo
    echo "and deletes these folders for good, with your settings, your own niri"
    echo "rules for Waxwing, calendar and clipboard history:"
    printf '%s' "$folders" | sed '/^$/d; s/^/  /'
else
    echo
    echo "Your settings stay in ${XDG_CONFIG_HOME:-$HOME/.config}/waxwing."
fi

if [ "$dry_run" = yes ]; then
    echo
    echo "This was a dry run, so nothing was changed."
    exit 0
fi

echo
printf 'Go ahead? [y/N] '
read -r answer
case "$answer" in
    y | Y | yes) ;;
    *)
        echo "Nothing was changed."
        exit 1
        ;;
esac

# shellcheck disable=SC2086
"$root" $remove

if [ "$purge" = yes ]; then
    printf '%s' "$folders" | while IFS= read -r folder; do
        if [ -n "$folder" ]; then
            rm -rf "$folder"
        fi
    done
fi

echo
echo "Waxwing is gone. If you let it colour other apps, a line that says waxwing"
echo "may still be in their settings. These files have one:"
# Only look in the files that Waxwing can add a line to.
config="${XDG_CONFIG_HOME:-$HOME/.config}"
grep -ls waxwing "$config"/gtk-[34].0/gtk.css "$config"/foot/foot.ini \
    "$config"/kitty/kitty.conf "$config"/alacritty/alacritty.toml \
    "$config"/ghostty/config "$config"/qt[56]ct/qt[56]ct.conf || echo "  (none)"
