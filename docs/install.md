# Installing Waxwing

Waxwing adds itself to your login screen, next to what you already have. Your
current desktop stays, and so does your niri setup in `~/.config/niri` if you
have one.

You need a computer with working graphics drivers. niri doesn't run without
them. In a virtual machine, turn on 3D acceleration.

**There is no package repository yet.** For now you either run `install.sh`,
which builds Waxwing from source, or build a package for your distro. This page
is the first way. [packaging.md](packaging.md) is the second.

## What has been tested

Waxwing has been used on a real computer and works well. The table is about the
tests before that, which ran in a test window.

| What | Where | How far |
|---|---|---|
| Everything on screen | niri 26.12 in a window on Ubuntu 24.04, without a graphics card | Bar, panels, launcher, Settings, notifications, lock screen, all looked at and clicked through |
| Recording, GIFs, copying text, drawing on pictures, saved workspaces, game mode | same | They really ran, and the files came out right |
| USB sticks, your phone, hotspot, Wi-Fi codes, charge limit | same | Only with stand-in programs, no real stick, phone or Wi-Fi |
| The login screen | same | Logged in through a stand-in for greetd, never the real one |
| Animations, window effects, weather | same | Each one ran and was looked at frame by frame. Without a graphics card we can't say how smooth they are |
| To-do list, focus candles, breaks, automations, backups, dancing bars, the 3D bird | same | They really ran. The music was a made-up test sound |
| The forecast | same | Only with a pretend server. The real open-meteo.com couldn't be reached from the test computer |
| The cursors, and importing themes | same | They showed up in niri, and six real themes from other people installed fine |
| App icons, and importing themes | same | Papirus and Humanity, the real ones, installed fine and showed on the bar, in the launcher and in Settings |
| The KDE Store | same | Only with a pretend store that answers like the real one. The real one couldn't be reached from the test computer |
| The battery panel | same | Only with a pretend battery |
| niri 26.04 | same | Setup, bar, wallpaper, window effects, launcher, quick settings, the to-do list and the 3D bird ran. The rest wasn't looked at |
| `make install` | Ubuntu 24.04 | Installed, and Waxwing ran from there |
| `.deb` and `.rpm` | Built on Ubuntu 24.04 | They build. Nobody has installed them |
| `install.sh` | Every distro it knows, only with `--dry-run` | It shows the right commands |
| Starting from a login screen | not in these tests | Tested with fake programs only |
| Real AMD, Intel and NVIDIA cards, two monitors, real sleep, real Wi-Fi | not in these tests | |

If you try one of the others, please open an issue and say how it went, also
when it worked.

## The short version

```
git clone https://github.com/OkuuCrow/waxwing
cd waxwing
./install.sh --dry-run    # shows what it would do
./install.sh
```

The script works on Debian, Ubuntu, Fedora, openSUSE, Arch, Void and Alpine,
and on distros based on them. It shows every command, asks once, and then runs
them. Read the part about your distro first, because some need an extra step.

Afterwards, log out and pick **Waxwing** on the login screen. On GDM (the GNOME
login screen) that's the gear in the corner after you click your name.

If something doesn't work, run `waxwing doctor`. It tells you what's missing
and which command fixes it.

## Arch and distros based on it

Nothing extra. niri and Quickshell are both in the official repositories.

To get a real package instead, build it with the PKGBUILD:

```
cd packaging/arch
makepkg -si
```

That needs a release on GitHub, and there isn't one yet.
[packaging.md](packaging.md) shows how to do it without a release.

## Fedora

Fedora 44 and 45 have niri 26.04, which works. Tapping Super to open the
overview needs 26.12. That's in the COPR of niri's author:

```
sudo dnf copr enable yalter/niri
```

Fedora's Quickshell is 0.2.1, and Waxwing needs 0.3. `install.sh` turns on the
COPR `errornointernet/quickshell`, which is the one on Quickshell's own install
page. A COPR is a repository made by one person and not checked by Fedora, so
decide if you're fine with that.

## openSUSE Tumbleweed

niri is in the official repository. We couldn't find an official Quickshell, so
if you don't have it yet, `install.sh` adds the repository that
[Quickshell's install page](https://quickshell.org/docs/v0.3.2/guide/install-setup/)
names, `home:AvengeMedia:danklinux` on the openSUSE Build Service. It's a
personal repository, not checked by openSUSE, so decide if you're fine with that.
It gets priority 110, which means openSUSE's own packages still go first.

If you'd rather not use it, build Quickshell yourself with
`packaging/niri/rpm/quickshell.spec`. After each Qt update you have to build it
again, or the bar won't start.

## openSUSE Leap 16.0

Leap has no niri package, so this is more work. You need to build niri,
xwayland-satellite and Quickshell from the spec files in `packaging/niri/rpm/`.
`packaging/niri/get-sources.sh` downloads the files for the first two. We don't
know yet if Leap's Rust is new enough (1.91). If you want something that just
works, use Tumbleweed.

## Debian 13

Debian has no niri package in any version, so you build it once:

1. Turn on backports. Debian 13 itself has an older Rust and no Quickshell.

   ```
   echo "deb http://deb.debian.org/debian trixie-backports main" | \
       sudo tee /etc/apt/sources.list.d/backports.list
   sudo apt update
   ```

2. Build and install niri and xwayland-satellite. This takes about half an hour
   and needs around 8 GB of free space.

   ```
   packaging/niri/build-debs.sh
   ```

3. Run `./install.sh`.

You have to repeat step 2 when a new niri comes out. apt doesn't do it for you.

Debian testing and unstable don't need backports. The rest is the same.

## Ubuntu

Ubuntu has no niri either. Which other parts it has depends on the version:

| Version | Quickshell | Rust | |
|---|---|---|---|
| 24.04 and older | no | too old | not supported |
| 25.10 | no | 1.85, too old | not supported |
| 26.04 LTS | no | 1.93 | works only if you build Quickshell yourself |
| 26.10 | 0.3.0 | 1.97 | build niri, then `./install.sh` |
| 27.04 | 0.3.2 | 1.97 | same |

On 26.10 and newer, do steps 2 and 3 from Debian 13. There are also PPAs with
niri made by other people. We haven't tried them.

## Void

niri, xwayland-satellite and Quickshell are all in the official repository, so
`./install.sh` is enough. You need elogind and D-Bus running, and a graphics
driver (`mesa-dri` for Intel and AMD). Void has no systemd, so niri starts
Waxwing itself. To get a real package, use `packaging/void/template`.

## Gentoo

niri and Quickshell are in the GURU overlay:

```
sudo eselect repository enable guru
sudo emaint sync -r guru
```

Then copy `packaging/gentoo/gui-apps/waxwing` to your own overlay and run
`ebuild waxwing-0.6.0.ebuild manifest` followed by
`emerge --ask gui-apps/waxwing`. This needs a release on GitHub.

## NixOS

Add this to your flake:

```nix
inputs.waxwing.url = "github:OkuuCrow/waxwing?dir=packaging/nix";
```

and to your NixOS configuration:

```nix
imports = [ inputs.waxwing.nixosModules.default ];
programs.waxwing.enable = true;
```

That also turns on niri, PipeWire, polkit and what the lock screen needs. There
is a Home Manager module too, `inputs.waxwing.homeModules.default`, for keeping
your settings in Nix. If you use it for settings, the Settings app can't save
changes.

## Atomic systems

On Silverblue, Kinoite, Bazzite, Aeon, Kalpa and MicroOS you can't copy files
into the system, so `install.sh` stops there. You need an `.rpm` of Waxwing and
you add it as a layer. Build the package on a normal Fedora or Tumbleweed
machine, or in a container (toolbox or distrobox), with the steps in
[packaging.md](packaging.md).

Silverblue, Kinoite and Bazzite:

```
sudo rpm-ostree install ./waxwing-0.6.0-1.*.rpm ./waxwing-wallpapers-0.6.0-1.*.rpm
systemctl reboot
```

MicroOS, Aeon and Kalpa:

```
sudo transactional-update pkg install ./waxwing-0.6.0-1.*.rpm ./waxwing-wallpapers-0.6.0-1.*.rpm
sudo reboot
```

Quickshell 0.3 has to come from a COPR or your own package here too. For a COPR
on Fedora, put its `.repo` file in `/etc/yum.repos.d/` first. If the new system
doesn't work, `rpm-ostree rollback` takes you back to the one before.

## Other distros

Alpine, Chimera, Artix and Guix are in [other-distros.md](other-distros.md).

## NVIDIA

Use the newest driver you can. niri can hold on to about 1 GB of graphics memory
with NVIDIA's driver. This file fixes it:

```
sudo mkdir -p /etc/nvidia/nvidia-application-profiles-rc.d
sudo cp /usr/local/share/waxwing/nvidia/50-waxwing-niri.json \
    /etc/nvidia/nvidia-application-profiles-rc.d/
```

If you installed a package, the file is in `/usr/share/waxwing/nvidia/`. Log out
and in again afterwards. It comes from
[niri's page about NVIDIA](https://niri-wm.github.io/niri/Nvidia.html).

## Updating

Download the new zip, unpack it and run `./install.sh` again. It replaces the old
version and keeps your settings. Log out and back in afterwards.

If you used git:

```
git pull
./install.sh
```

## Removing it

```
./uninstall.sh            # keeps your settings
./uninstall.sh --purge    # deletes them too
```

Both show what they do and ask first. niri, Quickshell and the other programs
stay, because you might use them for something else. If you installed a package,
remove it with your package manager.

## What gets installed

| Where | What |
|---|---|
| `/usr/local/bin` | `waxwingd`, `waxwing`, `waxwing-session`, `waxwing-greeter` |
| `/usr/local/share/waxwing` | the bar and panels, templates, wallpapers |
| `/usr/local/share/fonts/waxwing` | the fonts |
| `/usr/local/lib/systemd/user` | the services, they only run in a Waxwing session |
| `/usr/share/wayland-sessions/waxwing.desktop` | the entry on the login screen |
| `/etc/pam.d/waxwing` | lets the lock screen check your password |

There are also icons, tab completion for bash, zsh and fish, and these docs.
Packages use `/usr` in place of `/usr/local`. Your settings are in
`~/.config/waxwing`.
