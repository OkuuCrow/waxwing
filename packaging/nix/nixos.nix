# NixOS module. Turn it on with: programs.waxwing.enable = true;
self:
{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.programs.waxwing;
in
{
  options.programs.waxwing = {
    enable = lib.mkEnableOption "the Waxwing desktop";

    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.waxwing;
      defaultText = lib.literalMD "the package from this flake";
      description = "Which Waxwing package to use.";
    };
  };

  config = lib.mkIf cfg.enable {
    # This also brings the niri-session command, portals and the keyring.
    programs.niri.enable = true;

    environment.systemPackages = [
      cfg.package
      pkgs.foot
      pkgs.nautilus
      pkgs.xwayland-satellite
    ];

    services.displayManager.sessionPackages = [ cfg.package ];
    # 900 beats the "niri" that programs.niri picks, but not your own choice.
    services.displayManager.defaultSession = lib.mkOverride 900 "waxwing";

    systemd.packages = [ cfg.package ];
    # NixOS ignores the [Install] part of units from packages, so say it again.
    systemd.user.targets.waxwing.wantedBy = [ "graphical-session.target" ];

    # Without this the lock screen can't check your password.
    security.pam.services.waxwing = { };
    security.polkit.enable = true;

    fonts.packages = [ cfg.package ];

    # mkDefault means your own settings win.
    services.upower.enable = lib.mkDefault true;
    services.power-profiles-daemon.enable = lib.mkDefault true;
    services.pipewire = {
      enable = lib.mkDefault true;
      pulse.enable = lib.mkDefault true;
      wireplumber.enable = lib.mkDefault true;
    };
  };
}
