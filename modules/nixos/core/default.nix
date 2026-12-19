# Basics every NixOS host needs, whatever its role.
{
  imports = [
    ./nix.nix
    ./users.nix
    ./ssh.nix
  ];
}
