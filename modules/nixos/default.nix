# Shared NixOS base: every host gets this through mkHost.
{
  imports = [
    ./options.nix
    ./core
    ./disk
    ./impermanence
    ./snapper.nix
    ./vm-variant.nix
  ];
}
