# Use it like this in your own flake:
#   inputs.waxwing.url = "github:OkuuCrow/waxwing?dir=packaging/nix";
{
  description = "Waxwing, a desktop environment built on niri";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    # The source of Waxwing itself. It's two folders up from this file, but a
    # flake can't point there, so it gets the code from GitHub.
    waxwing-src = {
      url = "github:OkuuCrow/waxwing";
      flake = false;
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      waxwing-src,
    }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forEachSystem = make: nixpkgs.lib.genAttrs systems (system: make nixpkgs.legacyPackages.${system});
    in
    {
      packages = forEachSystem (pkgs: rec {
        waxwing = pkgs.callPackage ./package.nix { src = waxwing-src; };
        default = waxwing;
      });

      nixosModules.default = import ./nixos.nix self;
      homeModules.default = import ./home.nix self;
    };
}
