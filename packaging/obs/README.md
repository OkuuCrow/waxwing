# Building packages on the openSUSE Build Service

The [openSUSE Build Service](https://build.opensuse.org) (OBS) builds packages
for Debian, Ubuntu, Fedora and openSUSE for free, and gives you a repository
people can add. Nothing here has been uploaded yet. These steps are written
from the OBS documentation and have not been tried on the real server.

## Set it up once

1. Make an account on build.opensuse.org and install the `osc` command
   (`sudo zypper install osc`, `sudo apt install osc` or `sudo dnf install osc`).
2. Make a project called `home:OkuuCrow:waxwing`. On its Repositories page add:

   | Repository | Notes |
   |---|---|
   | openSUSE Tumbleweed | |
   | openSUSE Leap 16.0 | needs niri, xwayland-satellite and Quickshell from this project too |
   | Fedora 44 and 45 | niri is official there, Quickshell 0.3 isn't |
   | Debian 13 | also add `Debian:13:Backports` as a path, see below |
   | Debian testing, Debian unstable | |
   | Ubuntu 26.04, 26.10 and 27.04 | 26.04 also needs Quickshell |

3. Debian 13 has Rust 1.85, but Waxwing needs 1.91 and niri needs 1.88. The
   newer Rust and Quickshell are both in trixie-backports. In the project's
   Meta page, put the backports path above the normal one. Look up the exact
   name of the backports project on OBS, because it might have changed.

## The packages

| Package | Files | Needed on |
|---|---|---|
| `waxwing` | `packaging/obs/_service` | everything |
| `niri` | from `packaging/niri/get-sources.sh`, plus `niri/rpm/niri.spec` and `niri/debian/cargo-config.toml` | Debian, Ubuntu, Leap |
| `xwayland-satellite` | from the same script, plus `niri/rpm/xwayland-satellite.spec` | Debian, Ubuntu, Leap |
| `quickshell` | `niri/rpm/quickshell.spec` and the tar file it names | Leap, Fedora, maybe Tumbleweed |

For Ubuntu 26.04, take the Quickshell source package from Ubuntu 26.10 or newer
and upload that (`apt source quickshell`).

Turn a package off for repositories that already have a good one. Otherwise
people get our copy instead of the official one.

## Upload Waxwing

First put the source files on GitHub, because `_service` downloads them from
the release:

```
packaging/make-source.sh --deb
gh release create v0.1.0 dist/waxwing*
```

Then:

```
osc checkout home:OkuuCrow:waxwing
cd home:OkuuCrow:waxwing
osc mkpac waxwing
cp ~/waxwing/packaging/obs/_service waxwing/
cd waxwing
osc add _service
osc commit -m "Waxwing 0.1.0"
osc results
```

`osc results` shows how the builds are going. To build on your own computer
first, run `osc service runall` and then `osc build openSUSE_Tumbleweed`.

## Upload niri and the others

```
packaging/niri/get-sources.sh
osc mkpac niri
cp ~/waxwing/dist/niri/niri* ~/waxwing/packaging/niri/rpm/niri.spec \
   ~/waxwing/packaging/niri/niri/debian/cargo-config.toml niri/
cd niri && osc add * && osc commit -m "niri 26.12"
```

Do the same for `xwayland-satellite`.

## When Qt changes

Quickshell uses private parts of Qt. If Qt updates and Quickshell doesn't, the
bar and the lock screen crash when they start. Only Quickshell has this
problem. Waxwing itself is Rust and QML, so it doesn't need a rebuild.

- **OBS does it for you.** It rebuilds a package when something it was built
  with changes. This is the default, but check it in the project's Meta page:
  the repository should say `rebuild="transitive"` or have no `rebuild` part.
  It should not say `rebuild="local"`.
- **The new package has to refuse the wrong Qt.** `quickshell.spec` asks for the
  exact Qt it was built with. That way an update waits instead of breaking your
  desktop. Debian and Ubuntu do the same with `qt6-base-private-abi`.
- **To start a rebuild by hand:** `osc rebuild home:OkuuCrow:waxwing quickshell`.
- **Copies outside OBS** (COPR, AUR) have to be rebuilt by whoever runs them.

## For a new version

1. Change the version in `Cargo.toml`, `debian/changelog`, `waxwing.spec`,
   `PKGBUILD`, `.SRCINFO`, `void/template`, `nix/package.nix`, the name of the
   ebuild, and `_service`.
2. Run `packaging/make-source.sh --deb` and make the GitHub release.
3. Commit the new `_service` to OBS.
