# flake-parts module: what this flake offers to other flakes.
{ inputs, ... }:
let
  # Dev shell, formatter and git hooks as one flake-parts module. The modules from treefmt-nix and
  # git-hooks.nix are taken from THIS flake's inputs here, so a flake that imports the tooling
  # doesn't need those inputs itself (in its own modules, `inputs` would mean its inputs).
  tooling = {
    imports = [
      inputs.treefmt-nix.flakeModule
      inputs.git-hooks.flakeModule
      ./devshell.nix
      ./formatter.nix
      ./git-hooks.nix
    ];
  };
in
{
  imports = [
    # Declare the flake.flakeModules and flake.homeModules outputs (flake.nixosModules is built in).
    inputs.flake-parts.flakeModules.flakeModules
    inputs.home-manager.flakeModules.home-manager

    # This flake uses its own tooling too.
    tooling
  ];

  flake = {
    nixosModules = {
      # disko's and preservation's modules come from THIS flake's inputs (same reason as `tooling`
      # above), so an importing flake gets the disk layout and impermanence without inputs of its
      # own.
      default = {
        imports = [
          inputs.disko.nixosModules.disko
          inputs.preservation.nixosModules.default
          ../modules/nixos
        ];
      };
      # Not part of `default`: it builds an install medium, not a host.
      installer = ../modules/nixos/installer.nix;
    };
    homeModules.default = ../modules/home;
    flakeModules.default = tooling;
  };
}
