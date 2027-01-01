# Builds and installs Waxwing. Every package in packaging/ uses this file.
#
#   make                                  build
#   sudo make install PAM=fedora          install to /usr/local
#   make install DESTDIR=/tmp/x PREFIX=/usr PAM=debian    what packages do
#   sudo make uninstall                   remove it, use the same options
#   make check                            tests

PREFIX ?= /usr/local
DESTDIR ?=
SYSCONFDIR ?= /etc
BINDIR ?= $(PREFIX)/bin
DATADIR ?= $(PREFIX)/share
UNITDIR ?= $(PREFIX)/lib/systemd/user
PRESETDIR ?= $(PREFIX)/lib/systemd/user-preset
DINITDIR ?= $(PREFIX)/lib/dinit.d/user
SESSIONDIR ?= $(DATADIR)/wayland-sessions
PAMDIR ?= $(SYSCONFDIR)/pam.d
SHAREDIR = $(DATADIR)/waxwing
DOCDIR ?= $(DATADIR)/doc/waxwing
FONTDIR ?= $(DATADIR)/fonts/waxwing
# Debian and Ubuntu use zsh/vendor-completions here.
ZSHDIR ?= $(DATADIR)/zsh/site-functions
ICONDIR = $(DATADIR)/icons/hicolor

# Which file from session/pam to use: debian fedora suse arch void alpine
# gentoo, or none if your distro sets PAM up another way (NixOS).
PAM ?=
# Set to no on systems without systemd.
SYSTEMD ?= yes
# Set to yes on systems with dinit.
DINIT ?= no
# yes puts the "start me" link right in the files. Use it when nothing runs
# systemctl enable after installing (Arch, or installing from source).
ENABLE_UNITS ?= no

CARGO ?= cargo
CARGOFLAGS ?= --locked
CARGO_TARGET_DIR ?= target
export CARGO_TARGET_DIR
OUT = $(CARGO_TARGET_DIR)/release
COMPLETIONS = $(CARGO_TARGET_DIR)/completions

INSTALL ?= install
D = $(DESTDIR)

.PHONY: all build install uninstall check check-pam clean

all: build

build:
	$(CARGO) build --release $(CARGOFLAGS) -p waxwingd -p waxwing-cli
	mkdir -p $(COMPLETIONS)
	$(OUT)/waxwing completions bash > $(COMPLETIONS)/waxwing.bash
	$(OUT)/waxwing completions zsh > $(COMPLETIONS)/waxwing.zsh
	$(OUT)/waxwing completions fish > $(COMPLETIONS)/waxwing.fish

# Without a PAM file you couldn't unlock the screen, so refuse to guess.
check-pam:
	@if [ -z "$(PAM)" ]; then \
		echo "Say which PAM file to use, for example: make install PAM=fedora"; \
		echo "Choices: $$(ls session/pam | tr '\n' ' ')none"; \
		exit 1; \
	fi
	@if [ "$(PAM)" != none ] && [ ! -f "session/pam/$(PAM)" ]; then \
		echo "There is no session/pam/$(PAM). Choices: $$(ls session/pam | tr '\n' ' ')none"; \
		exit 1; \
	fi

# copy_tree FROM TO: copies every file in a folder and keeps the subfolders.
# Files called dev*.qml are only for testing.
define copy_tree
	cd $(1) && find . -type f ! -name '.*' ! -name 'dev*.qml' | while read -r file; do \
		$(INSTALL) -Dm644 "$$file" "$(D)$(2)/$$file" || exit 1; \
	done
endef

# with_paths FROM TO MODE: installs a file and fixes /usr/bin inside it
define with_paths
	$(INSTALL) -Dm$(3) $(1) "$(D)$(2)"
	sed -i 's#/usr/bin/waxwing#$(BINDIR)/waxwing#g; s#/usr/share/doc/waxwing#$(DOCDIR)#g' "$(D)$(2)"
endef

install: check-pam
	$(INSTALL) -Dm755 $(OUT)/waxwingd "$(D)$(BINDIR)/waxwingd"
	$(INSTALL) -Dm755 $(OUT)/waxwing "$(D)$(BINDIR)/waxwing"
	$(INSTALL) -Dm755 session/waxwing-session "$(D)$(BINDIR)/waxwing-session"
	# The login screen is only used if you set it up, see docs/login-screen.md.
	$(INSTALL) -Dm755 session/greeter/waxwing-greeter "$(D)$(BINDIR)/waxwing-greeter"
	$(INSTALL) -Dm644 session/greeter/niri.kdl "$(D)$(SHAREDIR)/greeter/niri.kdl"
	$(INSTALL) -Dm644 session/greeter/config.toml "$(D)$(SHAREDIR)/greeter/config.toml"

	$(call copy_tree,shell,$(SHAREDIR)/shell)
	$(call copy_tree,data,$(SHAREDIR)/data)
	$(call copy_tree,assets/logo,$(SHAREDIR)/assets/logo)
	$(call copy_tree,assets/icons,$(SHAREDIR)/assets/icons)
	$(call copy_tree,assets/shaders,$(SHAREDIR)/assets/shaders)
	$(call copy_tree,assets/bird3d,$(SHAREDIR)/assets/bird3d)
	$(call copy_tree,assets/sounds,$(SHAREDIR)/assets/sounds)
	$(call copy_tree,assets/cursors/Waxwing,$(DATADIR)/icons/Waxwing)
	$(call copy_tree,assets/cursors/Waxwing-Light,$(DATADIR)/icons/Waxwing-Light)
	# Apps ask for cursors by many names, so the others become links.
	while read -r other name; do \
		for theme in Waxwing Waxwing-Light; do ln -sf "$$name" "$(D)$(DATADIR)/icons/$$theme/cursors/$$other" || exit 1; done; \
	done < assets/cursors/aliases
	$(INSTALL) -Dm644 session/nvidia/50-waxwing-niri.json "$(D)$(SHAREDIR)/nvidia/50-waxwing-niri.json"

	for font in assets/fonts/*.ttf; do \
		$(INSTALL) -Dm644 "$$font" "$(D)$(FONTDIR)/$$(basename "$$font")" || exit 1; \
	done
	# The shell looks for the fonts next to its other files.
	ln -sfn ../../fonts/waxwing "$(D)$(SHAREDIR)/assets/fonts"
	$(INSTALL) -Dm644 assets/fonts/OFL.txt "$(D)$(DOCDIR)/fonts-OFL.txt"
	$(INSTALL) -Dm644 assets/logo/waxwing-icon.svg "$(D)$(ICONDIR)/scalable/apps/waxwing.svg"
	$(INSTALL) -Dm644 assets/logo/waxwing-symbolic.svg "$(D)$(ICONDIR)/symbolic/apps/waxwing-symbolic.svg"

	$(call with_paths,session/waxwing.desktop,$(SESSIONDIR)/waxwing.desktop,644)
	$(INSTALL) -Dm644 session/waxwing-settings.desktop "$(D)$(DATADIR)/applications/waxwing-settings.desktop"
	$(INSTALL) -Dm644 session/waxwing-annotate.desktop "$(D)$(DATADIR)/applications/waxwing-annotate.desktop"
	if [ "$(PAM)" != none ]; then $(INSTALL) -Dm644 "session/pam/$(PAM)" "$(D)$(PAMDIR)/waxwing"; fi

ifeq ($(SYSTEMD),yes)
	$(call with_paths,session/systemd/waxwing.target,$(UNITDIR)/waxwing.target,644)
	$(call with_paths,session/systemd/waxwingd.service,$(UNITDIR)/waxwingd.service,644)
	$(call with_paths,session/systemd/waxwing-shell.service,$(UNITDIR)/waxwing-shell.service,644)
	$(call with_paths,session/systemd/waxwing-cleanup.service,$(UNITDIR)/waxwing-cleanup.service,644)
	$(INSTALL) -Dm644 session/systemd/80-waxwing.preset "$(D)$(PRESETDIR)/80-waxwing.preset"
ifeq ($(ENABLE_UNITS),yes)
	mkdir -p "$(D)$(UNITDIR)/graphical-session.target.wants"
	ln -sf ../waxwing.target "$(D)$(UNITDIR)/graphical-session.target.wants/waxwing.target"
endif
endif
ifeq ($(DINIT),yes)
	$(call with_paths,session/dinit/waxwingd,$(DINITDIR)/waxwingd,644)
	$(call with_paths,session/dinit/waxwing-shell,$(DINITDIR)/waxwing-shell,644)
endif

	$(INSTALL) -Dm644 $(COMPLETIONS)/waxwing.bash "$(D)$(DATADIR)/bash-completion/completions/waxwing"
	$(INSTALL) -Dm644 $(COMPLETIONS)/waxwing.zsh "$(D)$(ZSHDIR)/_waxwing"
	$(INSTALL) -Dm644 $(COMPLETIONS)/waxwing.fish "$(D)$(DATADIR)/fish/vendor_completions.d/waxwing.fish"

	$(call copy_tree,docs,$(DOCDIR))
	for file in README.md CHANGELOG.md LICENSE; do \
		if [ -f "$$file" ]; then $(INSTALL) -Dm644 "$$file" "$(D)$(DOCDIR)/$$file" || exit 1; fi; \
	done

# Only removes Waxwing's own files and folders. Settings in your home stay.
uninstall:
	rm -f "$(D)$(BINDIR)/waxwingd" "$(D)$(BINDIR)/waxwing" "$(D)$(BINDIR)/waxwing-session" "$(D)$(BINDIR)/waxwing-greeter"
	rm -rf "$(D)$(SHAREDIR)" "$(D)$(FONTDIR)" "$(D)$(DOCDIR)"
	rm -rf "$(D)$(DATADIR)/icons/Waxwing" "$(D)$(DATADIR)/icons/Waxwing-Light"
	rm -f "$(D)$(ICONDIR)/scalable/apps/waxwing.svg" "$(D)$(ICONDIR)/symbolic/apps/waxwing-symbolic.svg"
	rm -f "$(D)$(SESSIONDIR)/waxwing.desktop" "$(D)$(DATADIR)/applications/waxwing-settings.desktop" "$(D)$(DATADIR)/applications/waxwing-annotate.desktop"
	rm -f "$(D)$(PAMDIR)/waxwing"
	rm -f "$(D)$(UNITDIR)/waxwing.target" "$(D)$(UNITDIR)/waxwingd.service"
	rm -f "$(D)$(UNITDIR)/waxwing-shell.service" "$(D)$(UNITDIR)/waxwing-cleanup.service"
	rm -f "$(D)$(UNITDIR)/graphical-session.target.wants/waxwing.target"
	rm -f "$(D)$(PRESETDIR)/80-waxwing.preset"
	rm -f "$(D)$(DINITDIR)/waxwingd" "$(D)$(DINITDIR)/waxwing-shell"
	rm -f "$(D)$(DATADIR)/bash-completion/completions/waxwing"
	rm -f "$(D)$(ZSHDIR)/_waxwing"
	rm -f "$(D)$(DATADIR)/fish/vendor_completions.d/waxwing.fish"

check:
	$(CARGO) test $(CARGOFLAGS)
	session/test-session.sh

clean:
	rm -rf "$(CARGO_TARGET_DIR)"
