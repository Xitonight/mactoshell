{
  description = "mactoshell — Material Design 3 Quickshell desktop shell for Hyprland";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs =
    {
      self,
      nixpkgs,
    }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      mactoshell = pkgs.callPackage ./nix/package.nix { };
    in
    {
      packages.${system} = {
        default = mactoshell;
        inherit mactoshell;
      };

      checks.${system} = {
        package = mactoshell;
      };

      nixosModules = {
        default = import ./nix/nixos-module.nix self;
        mactoshell = self.nixosModules.default;
      };

      homeManagerModules = {
        default = import ./nix/hm-module.nix self;
        mactoshell = self.homeManagerModules.default;
      };
    };
}
