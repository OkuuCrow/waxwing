#!/bin/sh
# Tests waxwing-session without starting a desktop. Fake versions of niri,
# systemctl and the rest write down how they were called, and we check that.
# Run it with: make check

here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/bin" "$work/home"
failed=0

cat > "$work/bin/fake" <<'END'
#!/bin/sh
name=$(basename "$0")
echo "$name $* config=${NIRI_CONFIG:-none}" >> "$LOG"
case "$name $*" in
    *is-active*) exit "${ACTIVE:-3}" ;;
    niri*) sleep "${SLOW:-0}"; exit "${NIRI_EXIT:-0}" ;;
    waxwingd*) exit "${WRITE_EXIT:-0}" ;;
esac
END
chmod +x "$work/bin/fake"
for name in systemctl niri-session niri waxwingd dbus-update-activation-environment; do
    ln -s fake "$work/bin/$name"
done

# The login shell reads this, like a real ~/.profile.
cat > "$work/home/.profile" <<END
export PATH="$work/bin:\$PATH"
export XDG_CONFIG_HOME="$work/home/my-config"
END

# This copy believes systemd is running, even inside a container.
sed 's#\[ -d /run/systemd/system \]#true#' "$here/waxwing-session" > "$work/with-systemd"
sed 's#\[ -d /run/systemd/system \]#false#' "$here/waxwing-session" > "$work/without-systemd"
chmod +x "$work/with-systemd" "$work/without-systemd"

run() {
    : > "$work/log"
    env -i LOG="$work/log" HOME="$work/home" SHELL=/bin/sh PATH="$work/bin:/usr/bin:/bin" \
        XDG_RUNTIME_DIR="$work" DBUS_SESSION_BUS_ADDRESS=fake "$@" 2>/dev/null
}

# check NAME PATTERN: the log has to contain the pattern
check() {
    if grep -q -- "$2" "$work/log"; then
        echo "ok    $1"
    else
        echo "FAIL  $1 (no \"$2\" in the log)"
        failed=1
    fi
}

check_missing() {
    if grep -q -- "$2" "$work/log"; then
        echo "FAIL  $1 (\"$2\" shouldn't be in the log)"
        failed=1
    else
        echo "ok    $1"
    fi
}

unset_line="unset-environment NIRI_CONFIG WAXWING_SESSION XCURSOR_PATH"
our_config="config=$work/home/my-config/waxwing/niri/config.kdl"

run "$work/with-systemd"
check "writes the config first" "^waxwingd --write-config"
check "niri gets our config, also when ~/.profile moves the config folder" "^niri-session -l $our_config"
check "cleans up after a normal logout" "$unset_line"

run NIRI_EXIT=134 "$work/with-systemd"
check "cleans up after niri crashes" "$unset_line"

run WRITE_EXIT=1 "$work/with-systemd"
check "still starts when the config can't be written" "^niri-session"

run ACTIVE=0 "$work/with-systemd"
check_missing "doesn't start a second niri" "^niri-session"
check_missing "leaves a running session's variables alone" "$unset_line"

run SLOW=1 "$work/with-systemd" &
sleep 0.5
pkill -TERM -f "$work/with-systemd"
wait
check "cleans up after being told to stop" "$unset_line"

run "$work/without-systemd"
check "runs niri directly without systemd" "^niri --session $our_config"

exit $failed
