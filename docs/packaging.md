# Making packages

Every package uses the same `Makefile`, so the files end up the same
everywhere. If you want to change what gets installed, change it there.

| Folder | For |
|---|---|
| `packaging/debian` | Debian and Ubuntu |
| `packaging/rpm` | Fedora and openSUSE, one spec for both |
| `packaging/arch` | Arch |
| `packaging/nix` | NixOS and Home Manager |
| `packaging/void` | Void |
| `packaging/gentoo` | Gentoo |
| `packaging/niri` | niri, xwayland-satellite and Quickshell, for distros that don't have them |
| `packaging/obs` | How to build all of it on the openSUSE Build Service |

Debian, Fedora, openSUSE, Arch and Void get three packages: `waxwing`,
`waxwing-wallpapers` (the photos, 6 MB) and `waxwing-doc`.

## The Makefile

```
make build
make install DESTDIR=/tmp/somewhere PREFIX=/usr PAM=fedora
```

`install` doesn't build anything, so it can run as root without cargo.

| Option | What it does |
|---|---|
| `DESTDIR` | Puts everything under this folder. Packages use it. |
| `PREFIX` | `/usr/local` if you don't say. Packages use `/usr`. |
| `PAM` | Which file from `session/pam` to use: `debian` `fedora` `suse` `arch` `void` `alpine` `gentoo`, or `none`. You have to choose, because a wrong one locks people out. |
| `SYSTEMD=no` | Leaves out the systemd units. |
| `ENABLE_UNITS=yes` | Puts in the link that starts Waxwing at login. For distros where nothing runs `systemctl enable` after installing. |
| `DINIT=yes` | Adds the dinit services. |
| `CARGO_TARGET_DIR` | Where cargo builds. Use the same one for `build` and `install`. |

There are more for single folders, like `UNITDIR` and `DOCDIR`. They're at the
top of the Makefile.

## The source files

Build servers have no internet, so the Rust libraries need to be in a file of
their own. This makes it:

```
packaging/make-source.sh          # tar.gz, vendor.tar.xz and the .spec
packaging/make-source.sh --deb    # also a Debian source package
```

They go in `dist/`. Set `DIST` to put them somewhere else.

## Debian and Ubuntu

```
packaging/make-source.sh --deb
cd dist
dpkg-source -x waxwing_0.6.0-1.dsc build
cd build
sudo apt build-dep .
dpkg-buildpackage -b -us -uc
sudo apt install ../waxwing_*.deb ../waxwing-wallpapers_*.deb
```

`apt install` needs niri 26.04 or newer. Debian and Ubuntu don't have it, so
run `packaging/niri/build-debs.sh` first. On Debian 13 add
`-t trixie-backports` to both apt commands.

## Fedora and openSUSE

```
packaging/make-source.sh
rpmbuild -bb --define "_sourcedir $PWD/dist" packaging/rpm/waxwing.spec
```

The packages are in `~/rpmbuild/RPMS`.

## Arch

The PKGBUILD downloads a release from GitHub. Until there is one, put the file
there yourself. makepkg uses it if it's already there:

```
packaging/make-source.sh
cp dist/waxwing-0.6.0.tar.gz packaging/arch/
cd packaging/arch
makepkg -si
```

Before uploading to the AUR, run `updpkgsums` and
`makepkg --printsrcinfo > .SRCINFO`.

## Rules for the systemd units

All four units have `ConditionEnvironment=WAXWING_SESSION=1`. They're turned on
for every user, but only do something in a Waxwing session. Please keep that
line if you change them. Without it Waxwing's bar would show up in GNOME.

`waxwing-session` sets that variable at login and removes it at logout.
`waxwing-cleanup.service` removes it if the script was killed.

`KillMode=process` is there because apps you open from the launcher can end up
in the same group as the service. Without it, restarting the bar would close
your apps.

## What was tested

PACK_TABLE

## Things to know

- **Quickshell has to match Qt exactly.** After a Qt update it needs a rebuild.
  Distros do that for their own package. `packaging/obs/README.md` explains it
  for ours. Waxwing itself doesn't need one.
- **Rust 1.91** is needed because of the notify-types library, although
  `Cargo.toml` says 1.82.
- The flake in `packaging/nix` has no `flake.lock` yet. Run `nix flake lock` in
  that folder and commit the file.
- The Void template and the ebuild need checksums, which only exist after the
  first release.
- Look at each distro's rules about AI-assisted work before you submit a
  package there, because AI was used on Waxwing.

## Files that are made by a script

They're all in the source already, so building a package doesn't need any of these tools.

| Script | Makes | Needs |
|---|---|---|
| `tools/make_schema.py` | `data/settings.json`, `docs/settings.md` | Python |
| `tools/make_icons.py` | `assets/icons`, `shell/parts/IconData.js` | Python |
| `tools/make_effects.py` | `assets/shaders` | qsb, from Qt's shader tools |
| `tools/make_sounds.py` | `assets/sounds` | Python |
| `tools/make_logo.py` | `assets/logo` | Python with numpy |
| `tools/make_cursors.py` | `assets/cursors` | rsvg-convert, numpy, Pillow |
| `tools/bird3d/render.py`, then `sheet.py` | `assets/bird3d` | Blender, numpy, Pillow |
