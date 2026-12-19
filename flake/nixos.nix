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
  };
}
