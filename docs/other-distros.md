# Other distros

Waxwing should build and run on the distros here, but **nobody has tested it on
any of them**. The steps come from reading their package lists and docs. If you
get one working, please tell us what you had to change.

They all lack systemd. That's fine. niri's config has a line that runs
`waxwing start`, and that starts the background service and the bar.

## Doing it by hand

This works anywhere, also on distros that `install.sh` doesn't know.

1. Install the required things from [dependencies.md](dependencies.md), and Rust
   1.91 or newer, a C compiler and make.
2. Build:

   ```
   make build
   ```

3. Find out which PAM file fits. Look in `/etc/pam.d`:

   | If you have | Use |
   |---|---|
   | `common-auth`, and the other files say `@include` | `PAM=debian` |
   | `common-auth`, and the other files say `include` | `PAM=suse` |
   | `system-auth` | `PAM=fedora` |
   | `base-auth` | `PAM=alpine` |

   This one matters. With the wrong file the lock screen can't check your
   password, and you'd have to restart from another console (Ctrl+Alt+F3).

4. Install:

   ```
   sudo make install SYSTEMD=no PAM=fedora SESSIONDIR=/usr/share/wayland-sessions
   ```

   Leave out `SYSTEMD=no` if you have systemd, and add `ENABLE_UNITS=yes`.

5. Before you lock the screen for real, open a second console to be safe, then
   lock with Super+Alt+L and try your password.

You also need something that sets `XDG_RUNTIME_DIR` and gives niri access to the
screen. That's elogind, or seatd with a login manager that sets the variable.

## Alpine

- niri 26.04 and xwayland-satellite are in the community repository.
- **Quickshell isn't packaged**, so you have to build it. Its
  [BUILD.md](https://github.com/quickshell-mirror/quickshell/blob/master/BUILD.md)
  lists what it needs.
- gammastep and qt6ct are only in the testing repository.
- Alpine edge has a new enough Rust. Check with `rustc --version` on a release.
- `./install.sh` knows Alpine and uses `PAM=alpine`.

## Artix

- niri and Quickshell should come from Artix's own or Arch's repositories.
- `./install.sh` sees it as Arch and leaves out the systemd parts.
- With dinit, read the part below.

## Chimera

- Chimera uses dinit and musl. We didn't check which packages it has.
- Look in `/etc/pam.d` to pick the PAM file.

## Guix

- Quickshell is in Guix. We didn't check niri.
- Guix doesn't use `/usr`, so `make install` isn't enough. You'd need a package
  definition that sets `PREFIX`, and a `screen-locker-service` entry for PAM in
  your system configuration. We don't have either yet.

## dinit

You don't have to do anything, because niri starts Waxwing. If you want dinit to
restart `waxwingd` when it crashes, add `DINIT=yes` to `make install`, then:

```
mkdir -p ~/.config/dinit.d/niri.d
ln -s /usr/local/lib/dinit.d/user/waxwingd ~/.config/dinit.d/niri.d/
ln -s /usr/local/lib/dinit.d/user/waxwing-shell ~/.config/dinit.d/niri.d/
```

They stop right away in a plain niri session. This needs niri built with dinit
support, and a dinit new enough for `restart = on-failure`. If dinit doesn't
find the services, move them to `/usr/lib/dinit.d/user`.

The two service files were tested with a real dinit, but with fake programs in
place of `waxwingd` and `waxwing`.
