# Installer ISO that lets the main user's SSH keys in as root. A fresh machine booted from it can be
# installed remotely (nixos-anywhere needs root over SSH) without first setting a password at its
# console. Build a nixosSystem from this module, set `my.user.sshKeys` and `nixpkgs.hostPlatform`,
# and take `config.system.build.isoImage`.
{ config, modulesPath, ... }:
let
  inherit (config.my) user;
in
{
  imports = [
    # The console-only installer from nixpkgs: sshd is on and root may log in, but root has no key.
    (modulesPath + "/installer/cd-dvd/installation-cd-minimal.nix")

    # The option declarations only: the installer is not a host, so none of the core modules
    # (users, locked-down sshd) apply to it.
    ./options.nix
  ];

  users.users.root.openssh.authorizedKeys.keys = user.sshKeys;
}
