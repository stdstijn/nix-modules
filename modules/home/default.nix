# Shared home-manager base: imported on every machine, NixOS or not. Who the user is (username,
# home directory, stateVersion) is set by the configuration that imports this.
{
  imports = [
    ./direnv.nix
    ./git.nix
  ];

  # Installs the `home-manager` command itself and keeps it in sync with the pinned input.
  programs.home-manager.enable = true;
}
