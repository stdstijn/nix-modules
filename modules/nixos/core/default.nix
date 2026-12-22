# Basics every NixOS host needs, whatever its role.
{
  imports = [
    ./boot.nix
    ./nix.nix
    ./users.nix
    ./ssh.nix
  ];
}
