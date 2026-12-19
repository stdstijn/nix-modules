# Nix itself on NixOS hosts.
{
  nix = {
    settings = {
      # Still experimental in Nix, but this whole repo is a flake.
      experimental-features = [
        "nix-command"
        "flakes"
      ];

      # Lets admins copy unsigned store paths to this host (remote deploys) and use extra
      # substituters. wheel members can become root with sudo anyway, so this grants nothing new.
      trusted-users = [
        "root"
        "@wheel"
      ];
    };

    # Systems come from this flake; a nix-channel next to it would be a second, unpinned nixpkgs.
    channel.enable = false;
  };
}
