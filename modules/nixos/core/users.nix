# The config is the only source of truth for users: `passwd` changes would be undone on the next
# activation anyway, and lost on every boot once the root filesystem is wiped.
{ config, pkgs, ... }:
let
  inherit (config.my) user;
in
{
  users = {
    mutableUsers = false;

    users.${user.name} = {
      isNormalUser = true;
      # Root has no password, so sudo through wheel is the only way to administer the system.
      extraGroups = [ "wheel" ];

      inherit (user) hashedPassword;
      openssh.authorizedKeys.keys = user.sshKeys;

      shell = pkgs.fish;
    };
  };

  # A login shell needs system-wide setup: Nix paths in its PATH, and completions that packages
  # install for it.
  programs.fish.enable = true;
}
