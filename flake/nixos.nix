# flake-parts module: NixOS systems, one entry per host under ./hosts/.
{ inputs, ... }:
let
  # Build a NixOS system from one host directory. Modules every host needs belong in this list,
  # so hosts only import what is specific to them.
  mkHost =
    hostModule:
    inputs.nixpkgs.lib.nixosSystem {
      modules = [
        inputs.self.nixosModules.default
        hostModule
      ];
    };
in
{
  flake.nixosConfigurations = {
    example = mkHost ../hosts/example;

    # Keeps the installer module evaluated by `nix flake check`. Without keys it lets nobody in over
    # SSH; an importer builds its own with `my.user.sshKeys` set.
    example-installer = inputs.nixpkgs.lib.nixosSystem {
      modules = [
        inputs.self.nixosModules.installer
        { nixpkgs.hostPlatform = "x86_64-linux"; }
      ];
    };
  };
}
