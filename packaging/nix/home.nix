# Home Manager module, for keeping your Waxwing settings in Nix.
# The desktop itself has to come from the NixOS module (or your distro),
# because a login screen entry and PAM can't be set up from your home folder.
self:
{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.programs.waxwing;
  toml = pkgs.formats.toml { };
in
{
  options.programs.waxwing = {
    enable = lib.mkEnableOption "Waxwing settings from Home Manager";

    settings = lib.mkOption {
      type = toml.type;
      default = { };
      example = {
        bar.height = 40;
        look.motion = "reduced";
      };
      description = ''
        What goes in ~/.config/waxwing/waxwing.toml. The names are in
        docs/settings.md. If you set anything here, the file is read-only and
        the Settings app can't save changes.
      '';
    };

    niriConfig = lib.mkOption {
      type = lib.types.lines;
      default = "";
      example = ''binds { Mod+T { spawn "kitty"; } }'';
      description = "What goes in ~/.config/waxwing/niri/user.kdl.";
    };
  };

  config = lib.mkIf cfg.enable {
    xdg.configFile."waxwing/waxwing.toml" = lib.mkIf (cfg.settings != { }) {
      source = toml.generate "waxwing.toml" cfg.settings;
    };
    xdg.configFile."waxwing/niri/user.kdl" = lib.mkIf (cfg.niriConfig != "") {
      text = cfg.niriConfig;
    };
  };
}
