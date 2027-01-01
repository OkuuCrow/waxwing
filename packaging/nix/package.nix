# The Waxwing package. flake.nix calls this.
{
  lib,
  rustPlatform,
  makeWrapper,
  src,
  brightnessctl,
  curl,
  gammastep,
  glib,
  grim,
  gsettings-desktop-schemas,
  niri,
  quickshell,
  slurp,
  wf-recorder,
  wireplumber,
  wl-clipboard,
  xdg-utils,
}:

let
  # Programs that Waxwing starts. On NixOS they aren't in /usr/bin, so we put
  # them on the PATH of our own programs.
  programs = [
    brightnessctl
    curl
    gammastep
    glib
    grim
    niri
    quickshell
    slurp
    wf-recorder
    wireplumber
    wl-clipboard
    xdg-utils
  ];
in
rustPlatform.buildRustPackage {
  pname = "waxwing";
  version = "0.6.0";
  inherit src;

  cargoLock.lockFile = src + "/Cargo.lock";

  nativeBuildInputs = [ makeWrapper ];

  # cargo has put the two programs in $out/bin by now. Our own Makefile adds the
  # other files, like in the other packages. The NixOS module sets up PAM.
  postInstall = ''
    mkdir -p built/release built/completions
    cp $out/bin/waxwing $out/bin/waxwingd built/release/
    for shell in bash zsh fish; do
      built/release/waxwing completions $shell > built/completions/waxwing.$shell
    done
    make install PREFIX=$out PAM=none CARGO_TARGET_DIR=built
  '';

  postFixup = ''
    for program in waxwing waxwingd waxwing-session waxwing-greeter; do
      wrapProgram $out/bin/$program \
        --prefix PATH : ${lib.makeBinPath programs} \
        --prefix XDG_DATA_DIRS : ${gsettings-desktop-schemas}/share/gsettings-schemas/${gsettings-desktop-schemas.name} \
        --set-default WAXWING_SHARE $out/share/waxwing
    done
  '';

  # Lets NixOS show Waxwing on the login screen.
  passthru.providedSessions = [ "waxwing" ];

  meta = {
    description = "Desktop environment built on the niri window manager";
    homepage = "https://github.com/OkuuCrow/waxwing";
    license = with lib.licenses; [
      gpl3Plus
      cc-by-sa-40
      ofl
    ];
    platforms = lib.platforms.linux;
    mainProgram = "waxwing";
  };
}
