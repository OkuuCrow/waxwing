# Copyright 2026 Jacob Holby
# Distributed under the terms of the GNU General Public License v3 or later

# niri and quickshell come from the GURU overlay, so turn that on first.
# Put this folder in your own overlay, then run: ebuild waxwing-0.6.0.ebuild manifest

EAPI=8

RUST_MIN_VER="1.91.0"

inherit cargo pam systemd xdg

DESCRIPTION="Desktop environment built on the niri window manager"
HOMEPAGE="https://github.com/OkuuCrow/waxwing"
# The second file has the Rust libraries. packaging/make-source.sh makes it.
SRC_URI="
	https://github.com/OkuuCrow/waxwing/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz
	https://github.com/OkuuCrow/waxwing/releases/download/v${PV}/${P}-vendor.tar.xz
"

LICENSE="GPL-3+ CC-BY-SA-4.0 OFL-1.1"
# Licences of the Rust libraries inside the programs
LICENSE+=" Apache-2.0 BSD ISC MIT Unicode-3.0 ZLIB"
SLOT="0"
KEYWORDS="~amd64"
IUSE="bluetooth +brightness +calendar-feeds networkmanager +night-light +portals +recording systemd +wallpapers"

RDEPEND="
	dev-libs/glib:2
	dev-qt/qtdeclarative:6
	dev-qt/qtsvg:6
	>=gui-apps/quickshell-0.3.0[layer-shell,pam,pipewire,policykit,session-lock,wayland]
	gui-apps/wl-clipboard
	>=gui-wm/niri-26.04[dbus,systemd?]
	media-video/wireplumber
	sys-apps/dbus
	sys-libs/pam
	x11-misc/xdg-utils
	bluetooth? ( net-wireless/bluez )
	brightness? ( app-misc/brightnessctl )
	calendar-feeds? ( net-misc/curl )
	networkmanager? ( net-misc/networkmanager )
	night-light? ( x11-misc/gammastep )
	recording? ( gui-apps/grim gui-apps/slurp gui-apps/wf-recorder )
	portals? (
		sys-apps/xdg-desktop-portal-gnome
		sys-apps/xdg-desktop-portal-gtk
	)
	!systemd? ( sys-auth/elogind )
"

ECARGO_VENDOR="${WORKDIR}/vendor"
QA_FLAGS_IGNORED="usr/bin/waxwing usr/bin/waxwingd"
QA_PRESTRIPPED="${QA_FLAGS_IGNORED}"

src_unpack() {
	cargo_src_unpack
}

src_compile() {
	cargo_src_compile -p waxwingd -p waxwing-cli

	# Put the results where our Makefile looks for them.
	mkdir -p built/release built/completions || die
	cp "$(cargo_target_dir)"/waxwing{,d} built/release/ || die
	local shell
	for shell in bash zsh fish; do
		built/release/waxwing completions "${shell}" > "built/completions/waxwing.${shell}" || die
	done
}

src_install() {
	emake install \
		DESTDIR="${D}" \
		PREFIX="${EPREFIX}/usr" \
		SYSCONFDIR="${EPREFIX}/etc" \
		DOCDIR="${EPREFIX}/usr/share/doc/${PF}" \
		UNITDIR="$(systemd_get_userunitdir)" \
		PAM=gentoo \
		SYSTEMD="$(usex systemd)" \
		ENABLE_UNITS=yes \
		CARGO_TARGET_DIR=built

	if ! use wallpapers; then
		rm -r "${ED}/usr/share/waxwing/data/wallpapers" || die
	fi
}
