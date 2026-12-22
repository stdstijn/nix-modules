# Nix itself on NixOS hosts.
{
  nix = {
    # Still experimental in Nix, but this whole repo is a flake.
    settings.experimental-features = [
      "nix-command"
      "flakes"
    ];

    # Systems come from this flake; a nix-channel next to it would be a second, unpinned nixpkgs.
    channel.enable = false;
  };
}
