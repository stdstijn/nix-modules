# Shared NixOS base: every host gets this through mkHost.
{
  imports = [
    ./options.nix
    ./core
    ./disk
    ./impermanence
    ./vm-variant.nix
  ];
}
